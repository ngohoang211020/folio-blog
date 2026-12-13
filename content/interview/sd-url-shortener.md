---
title: Design a URL shortener (like bit.ly) handling 100M new URLs per month.
topic: system-design
kind: concept
difficulty: medium
tags: [system-design, hashing, caching, base62, id-generation, kafka]
order: 10
spokenAnswer: >-
  I'd start by pinning down requirements: create a short link, redirect fast, optional custom alias and expiry, and
  click analytics. A hundred million new links a month is roughly forty writes a second, maybe four hundred at peak.
  Reads dominate, say a hundred to one, so around four thousand redirects a second on average and tens of thousands at
  peak. Over five years that's six billion links, a few terabytes, so storage is not the hard part, latency and
  availability of the redirect path are. For the code I avoid hashing the URL, because then I need collision checks.
  Instead each app node leases a block of IDs from a sequence, say a million at a time, and base62-encodes the number,
  which fits in seven characters for trillions of links. I'd add a small shuffle so codes aren't guessable. The data is
  a plain key-value lookup, so DynamoDB, Cassandra or a partitioned Postgres all work. Redirects hit a CDN and Redis
  first, because popularity follows a power law. I return 302 when we need analytics and publish a click event to Kafka
  asynchronously, so the redirect itself never waits on analytics. Finally, abuse control matters: rate limit creation
  and scan target URLs for malware.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A URL shortener is a **read-heavy key-value service** with one interesting write-side problem (generating short, unique, non-guessable codes) and one interesting read-side problem (serving redirects with single-digit-millisecond latency at very high availability). The winning design: **range-allocated 64-bit IDs → base62**, a **KV store** partitioned by code, **CDN + Redis** in front of reads, and **asynchronous click analytics** via Kafka.

## 1. Requirements

**Functional**
- `POST /links` with a long URL → short code (optional custom alias, optional expiry).
- `GET /{code}` → HTTP redirect to the long URL.
- Click analytics per link (counts, referrer, country, device).
- Owners can disable a link (abuse, takedown).

**Non-functional**
- Redirect p99 < 20 ms at the edge, availability ≥ 99.99% for redirects (writes can be 99.9%).
- Codes must be unique forever and ideally not enumerable.
- Analytics can be eventually consistent (seconds to minutes).

## 2. Capacity estimates

| Quantity | Calculation | Result |
|---|---|---|
| Writes | 100M / (30 × 86,400 s) | ≈ **40/s** avg, ~400/s peak |
| Reads | 100:1 read/write | ≈ **4,000/s** avg, 40k/s peak |
| Links over 5 years | 100M × 60 | **6 billion** |
| Row size | code 7 B + URL ~200 B + metadata | ~500 B with overhead |
| Storage | 6B × 500 B | **~3 TB** (+ replicas) |
| Click events | 4k/s × ~200 B | ~70 GB/day raw |
| Key space | 62⁷ | ≈ 3.5 × 10¹² |

The numbers tell you what matters: storage fits comfortably on a modest cluster, write throughput is trivial, and the real engineering is in the read path and in analytics volume.

## 3. API

```http
POST /v1/links
Authorization: Bearer …
Idempotency-Key: 3c8e…
{ "url": "https://example.com/very/long?x=1", "alias": "promo25", "expiresAt": "2027-01-31T00:00:00Z" }

→ 201 Created
Location: https://sho.rt/promo25
{ "code": "promo25", "shortUrl": "https://sho.rt/promo25", "expiresAt": "2027-01-31T00:00:00Z" }

GET /promo25        → 302 Found, Location: https://example.com/very/long?x=1
GET /v1/links/promo25/stats?from=…&to=…   → aggregated clicks
```

## 4. Data model

```sql
-- Logical model; physically a KV table partitioned by code
CREATE TABLE link (
  code        VARCHAR(16) PRIMARY KEY,   -- partition key
  long_url    TEXT        NOT NULL,
  owner_id    BIGINT,
  created_at  TIMESTAMPTZ NOT NULL,
  expires_at  TIMESTAMPTZ,
  status      SMALLINT    NOT NULL       -- ACTIVE, DISABLED
);
```

Access is almost entirely `get by code`, so DynamoDB (PK = code, TTL attribute for expiry), Cassandra, or Postgres hash-partitioned by code all work. A secondary index on `owner_id` serves "my links" pages. Analytics go to a separate column store (ClickHouse, Druid, or S3 + Athena), never to the link table.

## 5. Key generation, the core trade-off

| Option | How | Pros | Cons |
|---|---|---|---|
| Hash(URL) truncated | MD5/SHA-256 → first 7 base62 chars | same URL → same code, stateless | collisions; must check-and-retry; birthday paradox bites around a few million keys per prefix length |
| Random code | 7 random base62 chars | unguessable | collision check on every insert (conditional put) |
| **Counter + base62** | global sequence, leased in ranges | no collisions, no read-before-write | sequential codes are enumerable unless permuted |
| Snowflake-style | timestamp + worker + sequence | no coordination | 64-bit values → 11 chars, longer codes |
| Pre-generated key pool | offline job fills a table of unused codes | fast handout | extra service; must mark keys used atomically |

My default is **range allocation**: each node atomically grabs a block (for example 1M IDs) from a tiny coordination table or a DB sequence, then hands out IDs from memory. If a node crashes, its unused range is lost, which is fine with a 3.5-trillion space. To prevent enumeration I apply a reversible permutation (for example a Feistel network or multiply-by-odd-constant mod 62⁷) before encoding.

```java
/** Leases ID blocks from the database; thread-safe, lock-free in the hot path. */
@Component
public class RangeIdGenerator {
    private static final long BLOCK = 1_000_000;
    private final JdbcClient jdbc;
    private final ReentrantLock refill = new ReentrantLock();
    private volatile Range current = new Range(0, 0);

    public RangeIdGenerator(JdbcClient jdbc) { this.jdbc = jdbc; }

    public long next() {
        while (true) {
            Range r = current;
            long id = r.next.getAndIncrement();
            if (id < r.end) return id;
            refill.lock();
            try {
                if (current == r) {             // only one thread refills
                    long start = jdbc.sql("UPDATE id_block SET next_start = next_start + :b "
                                        + "WHERE name = 'link' RETURNING next_start - :b")
                                     .param("b", BLOCK).query(Long.class).single();
                    current = new Range(start, start + BLOCK);
                }
            } finally { refill.unlock(); }
        }
    }

    private static final class Range {
        final AtomicLong next; final long end;
        Range(long start, long end) { this.next = new AtomicLong(start); this.end = end; }
    }
}

final class Base62 {
    private static final char[] ALPHABET =
        "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz".toCharArray();
    private static final long SPACE = 3_521_614_606_208L;      // 62^7
    private static final long MULT  = 1_580_030_173L;           // odd, coprime with 62^7

    static String encode7(long id) {
        // id * MULT overflows a long, so do the modular multiply in BigInteger (fine at 400 writes/s)
        long n = BigInteger.valueOf(id).multiply(BigInteger.valueOf(MULT))
                           .mod(BigInteger.valueOf(SPACE)).longValueExact(); // bijection on [0, 62^7)
        char[] out = new char[7];
        for (int i = 6; i >= 0; i--) { out[i] = ALPHABET[(int) (n % 62)]; n /= 62; }
        return new String(out);
    }
}
```

Note: the multiplier must be coprime with 62⁷ (that is, not divisible by 2 or 31) for the mapping to be a bijection. It deters casual scraping; it is not cryptography.

Custom aliases go through a **conditional insert** (`attribute_not_exists(code)` in DynamoDB, `INSERT … ON CONFLICT DO NOTHING` in Postgres). Keep aliases and generated codes in the same namespace, and reserve generated codes to a fixed length or prefix so they never collide with user words.

## 6. Architecture

```mermaid
flowchart LR
  C[Browser] --> CDN["CDN edge (cache 302s briefly)"]
  CDN --> LB[Load balancer]
  LB --> R[Redirect service]
  LB --> W[Link API]
  R --> L1["L1 cache (Caffeine)"]
  R --> RC[(Redis cluster)]
  R --> DB[(KV store: code to url)]
  W --> IDG[ID range allocator]
  W --> DB
  W --> SCAN[URL safety scanner]
  R -- click event --> K[[Kafka clicks topic]]
  K --> AGG[Stream aggregator]
  AGG --> OLAP[(ClickHouse)]
```

Split read and write services: they scale differently and the redirect path should have the smallest possible dependency set.

## 7. Deep dives on bottlenecks

### The redirect path

Popularity follows a power law: a tiny fraction of links gets most clicks. Layers:

1. **CDN**: cache the redirect response for a short time (for example `Cache-Control: public, max-age=60`). This absorbs viral spikes but means clicks served at the edge don't reach your origin, so collect analytics from CDN logs or keep the TTL short.
2. **In-process L1** (Caffeine, a few hundred thousand entries): sub-microsecond lookups for the hottest codes, which also protects Redis from a hot key.
3. **Redis**: cache-aside with TTL plus jitter; cache negative lookups ("not found") for a short time so scanners guessing codes don't hammer the database.
4. **KV store**: single-partition point read, a few milliseconds.

```java
@GetMapping("/{code:[0-9A-Za-z]{4,16}}")
ResponseEntity<Void> redirect(@PathVariable String code, HttpServletRequest req) {
    LinkTarget t = cache.get(code, linkRepo::findActive);   // L1 → Redis → DB
    if (t == null || t.isExpired(clock.instant())) return ResponseEntity.notFound().build();
    clicks.publishAsync(new ClickEvent(code, clock.instant(), req.getHeader("Referer"),
                                       req.getHeader("User-Agent"), clientIp(req)));
    return ResponseEntity.status(HttpStatus.FOUND)
                         .location(URI.create(t.longUrl()))
                         .header(HttpHeaders.CACHE_CONTROL, "private, max-age=0")
                         .build();
}
```

`publishAsync` uses a Kafka producer with `acks=1` or `acks=all` and `linger.ms` batching; if Kafka is down, drop or buffer the event locally rather than failing the redirect. Analytics are never allowed to break redirects.

### 301 vs 302 (vs 307/308)

| Code | Browser caches? | Analytics | Use when |
|---|---|---|---|
| 301 Moved Permanently | yes, potentially forever | lose repeat clicks | static, analytics not needed |
| 302 Found | no (unless headers say so) | every click hits you | default for shorteners |
| 307 / 308 | like 302 / 301 but preserve method | same | rarely matters for GET |

### Analytics at scale

Click events land in Kafka partitioned by code. A stream job (Kafka Streams or Flink) pre-aggregates per code per minute and writes to ClickHouse. Raw events go to S3 for reprocessing. Hot links produce hot partitions; pre-aggregate in the producer (count locally for one second, emit one event) if a single link can do tens of thousands of clicks per second.

### Expiry and deletion

Store `expires_at`; check it lazily on read and let DynamoDB TTL or a background job delete rows later. Purge CDN and Redis on disable (takedowns must be fast, so issue explicit CDN invalidations).

## 8. Production story

A marketing team posts one link to a TV ad: traffic jumps from 4k/s to 120k/s on a single code within seconds. With only Redis, every request for that key lands on one Redis shard, which saturates its single-threaded command loop. What saves you is the CDN cache plus the in-process L1 cache: the origin sees a few hundred requests per second and Redis sees almost nothing for that key. The analytics topic, partitioned by code, develops one hot partition; producer-side aggregation fixes it. Lesson: design the read path for the hottest key, not the average key.

## 9. Trade-offs summary

| Decision | Choice | Why | Cost |
|---|---|---|---|
| Code generation | range-leased counter + permutation | no collisions, no coordination per write | lost ranges on crash |
| Store | KV (DynamoDB/Cassandra) | point reads, linear scale | weaker ad-hoc querying |
| Redirect | 302 + async events | analytics without latency | more origin load than 301 |
| Caching | CDN + L1 + Redis | absorbs viral spikes | takedowns need invalidation |

## Common follow-ups

- **"Same long URL twice: same code?"** Usually no; different owners want separate analytics. If dedup is required, keep an index of `hash(url, owner)` to existing code.
- **"How do you make it multi-region?"** Redirects are read-mostly: replicate the KV store globally (DynamoDB global tables), serve reads locally. Give each region its own ID ranges so writes never conflict.
- **"How short can codes be?"** 6 chars = 56 billion, enough for decades at this rate; 7 gives headroom.
- **"How do you stop abuse?"** Rate limit creation per account/IP, check URLs against Safe Browsing-style lists at creation and periodically, show an interstitial for flagged links.

## Pitfalls

- Hashing URLs and ignoring collisions, or doing read-then-write without a conditional put.
- Sequential, guessable codes that let anyone enumerate private links.
- Synchronously writing analytics in the redirect path.
- Using 301 and then wondering why click counts are low.
- Forgetting negative caching, so code-guessing bots hit the database.

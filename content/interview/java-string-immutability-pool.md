---
title: Why is String immutable, and what are the String pool and compact strings?
topic: core-java
kind: concept
difficulty: easy
tags: [string, memory, string-pool, compact-strings, interning, gc]
order: 60
spokenAnswer: >-
  String is immutable for a few connected reasons. Security, because strings carry class names, file paths, URLs,
  SQL and credentials, and if a string could change after it passed a permission or validation check you would get
  time-of-check to time-of-use bugs. Thread safety, because an immutable string can be shared between threads without
  any synchronization. And performance, because immutability lets the JVM cache the hash code inside the string,
  which makes strings great HashMap keys, and lets it share one instance between many references through the string
  pool. Literals and compile-time constants are interned automatically into that pool, which has lived on the normal
  heap since Java 7, so it is garbage collected. new String always creates a separate object, which is why I always
  compare with equals and never with double equals. Since Java 9, compact strings store text that fits in Latin-1 as
  one byte per character in a byte array, with a coder flag, and fall back to UTF-16 only when needed, which roughly
  halves string memory for typical Western text. Concatenation with plus is compiled to an invokedynamic call to
  StringConcatFactory since Java 9, so simple concatenation is fine, but inside loops I still use StringBuilder. For
  heaps dominated by duplicate strings I can enable G1 string deduplication.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

`String` is a `final` class wrapping a private `final byte[]` that is never exposed or modified. That single decision enables **security** (values cannot change after validation), **thread safety** (free sharing), **hash caching** (fast map keys) and **sharing** (the string pool, substring-free reuse, deduplication). Since Java 9, **compact strings** use 1 byte per char for Latin-1 text, and `+` concatenation is generated at runtime via `invokedynamic`.

## What a String looks like inside (JDK 9+)

```java
public final class String implements java.io.Serializable, Comparable<String>, CharSequence {
    @Stable private final byte[] value;   // the characters, LATIN1 or UTF16 encoded
    private final byte coder;             // 0 = LATIN1, 1 = UTF16
    private int hash;                     // cached hashCode, 0 until computed
    private boolean hashIsZero;           // JDK 13+: distinguishes "computed and 0" from "not computed"
    ...
}
```

Memory (64-bit HotSpot, compressed oops): a `String` object header plus fields is about 24 bytes, plus the `byte[]` with its own ~16-byte header. So `"hello"` costs roughly 24 + 16 + 5 (padded to 24) = around 48 bytes. Before Java 9, with a `char[]`, the same string needed 10 bytes of character data instead of 5.

## Why immutability: the four arguments

| Reason | Concrete scenario if String were mutable |
|---|---|
| Security | `checkPermission(path)` passes, then another reference mutates `path` to `/etc/shadow` before `open(path)` |
| Class loading | `Class.forName(name)` validated `name`, then it changes to load an attacker's class |
| Hash-based collections | Mutate a key in a `HashMap` and the entry is lost in the wrong bucket |
| Thread safety | Every shared string would need defensive copies or locks |
| Caching hash | Safe only because the content can never change; `hash` field is a benign race |

The cached `hash` is not final, yet `String` is still thread-safe: two threads racing to compute it write the same value, and an `int` write is atomic.

## The String pool

```mermaid
flowchart LR
    subgraph Heap
        P["String pool (StringTable, native hashtable of references)"]
        A["String 'order' (literal)"]
        B["String 'order' (new String)"]
    end
    L1["a = literal order"] --> A
    L2["b = literal order"] --> A
    L3["c = new String(order)"] --> B
    P --> A
```

- Every string **literal** and compile-time constant expression (`"a" + "b"`, `final` constants) is interned: identical literals across all classes share one instance.
- `new String("order")` always creates a new object (it shares the backing array in modern JDKs, but the identity differs).
- `intern()` returns the canonical pooled instance, adding it if absent.
- Since **Java 7** pooled strings live on the regular heap and are collectable. In Java 6 they were in PermGen, a classic source of `OutOfMemoryError: PermGen space`.
- The pool itself is a hashtable in native memory (`StringTable`). Its initial size is tunable with `-XX:StringTableSize` (around 65,536 buckets by default in recent JDKs, which can also grow the table concurrently); `jcmd <pid> VM.stringtable` shows statistics.

```java
String a = "order";
String b = "ord" + "er";                 // compile-time constant -> same pooled instance
String part = "ord";
String c = part + "er";                  // runtime concatenation -> new object
System.out.println(a == b);              // true
System.out.println(a == c);              // false
System.out.println(a == c.intern());     // true
System.out.println(a.equals(c));         // true: always use equals
```

### Should you call `intern()` yourself?

Rarely. It can save memory when you have millions of repeated values (country codes, status strings parsed from a feed), but the lookup costs a native hashtable access and contends under high concurrency. A `ConcurrentHashMap<String,String>`-based deduplicator or simply G1 string deduplication is usually better.

## Compact strings (JEP 254, Java 9)

```mermaid
flowchart TD
    A[new String from chars] --> B{all chars below U+0100?}
    B -- yes --> C["coder = LATIN1, 1 byte per char"]
    B -- no --> D["coder = UTF16, 2 bytes per char"]
    C --> E[methods dispatch on coder]
    D --> E
```

- Most strings in typical backend apps (JSON keys, identifiers, English text, URLs) are pure Latin-1, so they use **half the memory** of Java 8.
- Each method branches on `coder`, with intrinsics for hot operations (`equals`, `indexOf`, `compareTo`), so performance generally improved.
- A single non-Latin-1 char (an emoji, Vietnamese diacritics like "ơ", Chinese) makes the whole string UTF-16.
- Can be disabled with `-XX:-CompactStrings`, which almost nobody should do.

## Concatenation (JEP 280, Java 9)

```java
String msg = "Order " + id + " failed for " + user;  // javac emits invokedynamic
```

`javac` no longer hard-codes `StringBuilder` chains; it emits an `invokedynamic` to `StringConcatFactory.makeConcatWithConstants`, and the JVM generates an optimized strategy at runtime that pre-computes the exact length and copies directly into one byte array. So simple concatenation is fast and readable.

In loops, though, each iteration still creates a new string and copies everything so far: O(n²).

```java
// Bad: quadratic copying for 100k ids
String csv = "";
for (long id : ids) csv += id + ",";

// Good
var sb = new StringBuilder(ids.size() * 8);   // pre-size to avoid internal array growth
for (long id : ids) sb.append(id).append(',');

// Often best: intent-revealing
String csv2 = ids.stream().map(String::valueOf).collect(Collectors.joining(","));
```

## Substring, a historic memory leak

Before Java 7u6, `substring` shared the parent's `char[]` with an offset. Taking a 10-char substring of a 10 MB HTTP body kept the whole 10 MB alive. Since 7u6, `substring` copies the range. It is a good interview anecdote about the trade-off between sharing and retention.

## G1 string deduplication

`-XX:+UseStringDeduplication` (G1 since Java 8u20; also Shenandoah, ZGC, Parallel and Serial since JDK 18) makes the GC find strings with identical content and point them to **one shared backing array**. It does not merge the `String` objects themselves (identity is preserved) and only processes strings that survived a few collections. Useful when heap dumps show `byte[]` from duplicate strings as a top consumer; check with `-Xlog:stringdedup*=debug`.

## Comparison: String vs StringBuilder vs StringBuffer

| | String | StringBuilder | StringBuffer |
|---|---|---|---|
| Mutability | immutable | mutable | mutable |
| Thread-safe | yes (immutable) | no | yes, synchronized methods |
| Typical use | values, keys, constants | building text in one thread | legacy; rarely needed |

## Production story

An ingestion service parsed CSV feeds with tens of millions of rows; every row held strings like `"VN"`, `"ACTIVE"`, `"VND"`. A heap dump in Eclipse MAT showed over half the old generation was `byte[]` from duplicate strings. Two changes fixed it: canonicalizing the low-cardinality columns through a small `Map<String,String>` at parse time, and enabling string deduplication for the rest. Old-gen occupancy after GC dropped by roughly 40%, and full GCs disappeared.

## Common follow-ups

- **"How many objects does `new String("a")` create?"** Up to two: the literal `"a"` in the pool (created when the class's constant is resolved, if not already present) and the new `String` object on the heap.
- **"Why `char[]` for passwords?"** You can zero a `char[]` after use; a `String` stays in memory until GC and may be interned or copied. In practice frameworks often hand you a String anyway, so it is defense in depth.
- **"Is `switch` on strings efficient?"** It compiles to a `hashCode` switch plus `equals` checks.
- **"`String.valueOf(null)`?"** With a `char[]` overload it can throw NPE; `String.valueOf((Object) null)` returns `"null"`.
- **"Text blocks?"** Java 15 `"""` literals are regular `String`s, interned like other literals.

## Pitfalls

- Comparing strings with `==`.
- `+=` in loops building large strings.
- `String.format` in hot paths (slow parsing); use concatenation or a logger's parameterized messages.
- Calling `intern()` on unbounded, user-controlled input.
- Logging with `log.debug("x=" + expensive())` instead of `log.debug("x={}", value)`.
- Assuming `toUpperCase()`/`toLowerCase()` without a `Locale` is safe (Turkish dotless i problem); use `Locale.ROOT`.

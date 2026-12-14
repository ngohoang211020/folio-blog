---
title: "Computer Networking Essentials (Part 3): DNS, Anycast Routing & TLS 1.3 Handshake"
excerpt: "How recursive DNS turns hostnames into IPs, how Anycast sends users to the nearest edge POP, and how TLS 1.3 gets encrypted 1-RTT handshakes."
category: "network"
tags:
  - dns
  - tls
  - https
  - anycast
  - security
status: "published"
series: "Computer Networking Essentials"
part: 3
createdAt: "2026-12-03T06:20:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** DNS turns names into IPs, using layers of caches (`TTL`). **Anycast** uses BGP to send users to the closest POP, and all POPs share the same IP. **TLS 1.3** encrypts a connection in 1 round trip, with forward secrecy.

## How DNS Resolution Works

1. First, the browser checks the local OS cache and the resolver cache (`1.1.1.1` or `8.8.8.8`).
2. If the cache has no answer, the **Recursive Resolver** asks the servers in order: **Root (`.`)**, then **TLD (`.com`)**, then the **Authoritative Nameserver** for `api.example.com`.
3. These are the key DNS records: `A` (IPv4), `AAAA` (IPv6), `CNAME` (an alias, and never put it on the zone apex!), `MX` (mail), `TXT` (SPF, DKIM, or domain verification).

```mermaid
flowchart LR
    Client["Client"] --> Rec["Recursive Resolver (1.1.1.1)"]
    Rec -->|"1. Where is .com?"| Root["Root Server"]
    Rec -->|"2. Where is example.com?"| TLD["TLD Server (.com)"]
    Rec -->|"3. IP of api.example.com?"| Auth["Authoritative NS"]
```

## Anycast & TLS 1.3

- **Anycast**: Many data centers around the world announce the **exact same IP prefix** through BGP. Internet routers then send each user's packets to the nearest edge POP in network terms. This is how Cloudflare DNS (`1.1.1.1`) works. It also helps soak up DDoS attacks across the globe.
- **TLS 1.3**: It drops the old RSA key exchange. Instead, it uses Ephemeral Diffie-Hellman (`ECDHE`), which guarantees **Perfect Forward Secrecy**. It also removes weak ciphers. And it finishes the encryption setup in **1-RTT**, compared to 2-RTT in TLS 1.2.

```bash
# Inspect live DNS & TLS handshake timing
dig +short api.cloudflare.com
curl -w "dns=%{time_namelookup}s tcp=%{time_connect}s tls=%{time_appconnect}s ttfb=%{time_starttransfer}s\n" -o /dev/null -s https://cloudflare.com
```

## Recommended Sources

- [Cloudflare Learning Center — How DNS & TLS 1.3 Work](https://www.cloudflare.com/learning/dns/what-is-dns/)
- [Cloudflare Learning Center — What Is Anycast?](https://www.cloudflare.com/learning/cdn/glossary/anycast-network/)

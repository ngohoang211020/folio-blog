---
title: "Computer Networking Essentials (Part 3): DNS, Anycast Routing & TLS 1.3 Handshake"
excerpt: "How recursive DNS resolves hostnames, how Anycast routes users to the nearest edge POP, and how TLS 1.3 achieves encrypted 1-RTT handshakes."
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
> **TL;DR:** DNS translates names to IPs using hierarchical caches (`TTL`), **Anycast** routes users to the closest POP sharing the same IP via BGP, and **TLS 1.3** encrypts connections in 1 round-trip with forward secrecy.

## How DNS Resolution Works

1. Browser checks local OS / resolver cache (`1.1.1.1` or `8.8.8.8`).
2. On a cache miss, the **Recursive Resolver** queries **Root (`.`)** -> **TLD (`.com`)** -> **Authoritative Nameserver** for `api.example.com`.
3. Key DNS Records: `A` (IPv4), `AAAA` (IPv6), `CNAME` (alias—never place on zone apex!), `MX` (mail), `TXT` (SPF/DKIM/domain verification).

```mermaid
flowchart LR
    Client["Client"] --> Rec["Recursive Resolver (1.1.1.1)"]
    Rec -->|"1. Where is .com?"| Root["Root Server"]
    Rec -->|"2. Where is example.com?"| TLD["TLD Server (.com)"]
    Rec -->|"3. IP of api.example.com?"| Auth["Authoritative NS"]
```

## Anycast & TLS 1.3

- **Anycast**: Multiple global data centers announce the **exact same IP prefix** via BGP. Internet routers automatically forward user packets to the topologically nearest edge POP—powering Cloudflare DNS (`1.1.1.1`) and global DDoS absorption.
- **TLS 1.3**: Drops legacy RSA key exchange (guaranteeing **Perfect Forward Secrecy** via Ephemeral Diffie-Hellman `ECDHE`), removes weak ciphers, and finishes encryption negotiation in **1-RTT** (vs 2-RTT in TLS 1.2).

```bash
# Inspect live DNS & TLS handshake timing
dig +short api.cloudflare.com
curl -w "dns=%{time_namelookup}s tcp=%{time_connect}s tls=%{time_appconnect}s ttfb=%{time_starttransfer}s\n" -o /dev/null -s https://cloudflare.com
```

## Recommended Sources

- [Cloudflare Learning Center — How DNS & TLS 1.3 Work](https://www.cloudflare.com/learning/dns/what-is-dns/)
- [Cloudflare Learning Center — What Is Anycast?](https://www.cloudflare.com/learning/cdn/glossary/anycast-network/)

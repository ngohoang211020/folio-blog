---
title: "Computer Networking Essentials (Part 2): TCP Handshake, Congestion Control, UDP & QUIC"
excerpt: "Inside TCP's 3-way handshake, sliding window flow control, Head-of-Line blocking, and how Google's QUIC over UDP eliminates HoL stalls."
category: "network"
tags:
  - tcp
  - udp
  - quic
  - networking
status: "published"
series: "Computer Networking Essentials"
part: 2
createdAt: "2026-12-03T06:10:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** TCP gives ordered reliable byte streams (`SYN -> SYN-ACK -> ACK`), but one dropped packet stalls all multiplexed streams (**Head-of-Line blocking**); **QUIC** rebuilds independent streams over UDP to fix it.

## TCP vs UDP vs QUIC

| Property | TCP | UDP | QUIC (RFC 9000) |
| :--- | :--- | :--- | :--- |
| **Connection setup** | 1-RTT (`SYN`, `SYN-ACK`, `ACK`) | Connectionless (0-RTT) | 1-RTT combined transport + TLS 1.3 (0-RTT resume) |
| **Reliability & Order** | Guaranteed strict ordered stream | Best-effort unordered datagrams | Reliable & ordered **per independent stream** |
| **Head-of-Line Blocking** | Yes — 1 lost packet stalls entire socket | None | Eliminated across independent streams |
| **Connection Migration** | Breaks if client IP changes (Wi-Fi -> 5G) | Stateless | Uses `Connection ID` — survives Wi-Fi/5G handoff |

```mermaid
sequenceDiagram
    autonumber
    participant C as "Client"
    participant S as "Server"
    C->>S: "TCP SYN (seq=x)"
    S-->>C: "TCP SYN-ACK (seq=y, ack=x+1)"
    C->>S: "TCP ACK (ack=y+1) + TLS ClientHello"
```

## Flow Control vs Congestion Control

- **Flow Control (`rwnd`)**: Receiver advertises free socket buffer space so a fast sender never overwhelms a slow consumer.
- **Congestion Control (`cwnd`)**: Sender estimates network capacity (Cubic, BBR) using slow start and packet loss/RTT signals so links don't collapse under congestion.

## Key Pitfalls & Takeaways

- **TIME_WAIT Exhaustion**: Closing thousands of short-lived outbound TCP connections per second leaves sockets in `TIME_WAIT` (ephemeral port starvation). Always use **persistent HTTP keep-alive connection pools** between microservices!

## Recommended Sources

- [Cloudflare Learning Center — What Is QUIC & TCP/UDP](https://www.cloudflare.com/learning/performance/what-is-http3/)
- [GeeksforGeeks — TCP 3-Way Handshake & Congestion Control](https://www.geeksforgeeks.org/tcp-3-way-handshake-process/)

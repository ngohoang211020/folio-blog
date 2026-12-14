---
title: "Computer Networking Essentials (Part 2): TCP Handshake, Congestion Control, UDP & QUIC"
excerpt: "A look at TCP's 3-way handshake, sliding window flow control, Head-of-Line blocking, and how Google's QUIC over UDP removes HoL stalls."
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
> **TL;DR:** TCP gives you reliable byte streams in order (`SYN -> SYN-ACK -> ACK`). But one dropped packet stalls every stream that shares the connection. We call this **Head-of-Line blocking**. **QUIC** fixes it by building independent streams on top of UDP.

## TCP vs UDP vs QUIC

| Property | TCP | UDP | QUIC (RFC 9000) |
| :--- | :--- | :--- | :--- |
| **Connection setup** | 1-RTT (`SYN`, `SYN-ACK`, `ACK`) | No connection (0-RTT) | 1-RTT for transport and TLS 1.3 together (0-RTT on resume) |
| **Reliability & Order** | One stream, always in strict order | Best-effort datagrams, no order | Reliable and in order **for each independent stream** |
| **Head-of-Line Blocking** | Yes. 1 lost packet stalls the whole socket | None | Gone, because streams are independent |
| **Connection Migration** | Breaks if the client IP changes (Wi-Fi -> 5G) | Stateless | Uses a `Connection ID`, so it survives a Wi-Fi/5G switch |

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

- **Flow Control (`rwnd`)**: The receiver tells the sender how much free socket buffer space it has. This way, a fast sender never floods a slow consumer.
- **Congestion Control (`cwnd`)**: The sender guesses how much the network can carry (Cubic, BBR). It uses slow start, plus signals like packet loss and RTT. This keeps links from collapsing when traffic is heavy.

## Key Pitfalls & Takeaways

- **TIME_WAIT Exhaustion**: Say you close thousands of short-lived outbound TCP connections every second. Those sockets stay in `TIME_WAIT`, and you run out of ephemeral ports (port starvation). So between microservices, always use **persistent HTTP keep-alive connection pools**!

## Recommended Sources

- [Cloudflare Learning Center — What Is QUIC & TCP/UDP](https://www.cloudflare.com/learning/performance/what-is-http3/)
- [GeeksforGeeks — TCP 3-Way Handshake & Congestion Control](https://www.geeksforgeeks.org/tcp-3-way-handshake-process/)

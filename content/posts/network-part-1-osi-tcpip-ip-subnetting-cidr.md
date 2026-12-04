---
title: "Computer Networking Essentials (Part 1): OSI vs TCP/IP, IP Addressing, CIDR & NAT"
excerpt: "How data is encapsulated across OSI & TCP/IP layers, reading CIDR subnet masks, and how NAT translates private VPC IPs to the public internet."
category: "network"
tags:
  - networking
  - osi-model
  - tcp-ip
  - cidr
  - nat
status: "published"
series: "Computer Networking Essentials"
part: 1
createdAt: "2026-12-03T06:00:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Every request wraps payload inside TCP segments, IP packets, and Ethernet frames (`L7 -> L4 -> L3 -> L2`), while **CIDR** partitions IP ranges and **NAT** maps private subnets to public gateways.

## OSI (7 Layers) vs TCP/IP (4 Layers)

| OSI Layer | TCP/IP Layer | Key Protocols / Hardware | PDU |
| :--- | :--- | :--- | :--- |
| 7. Application / 6. Presentation / 5. Session | **Application** | HTTP, DNS, gRPC, TLS | Data |
| 4. Transport | **Transport** | TCP, UDP, QUIC | Segment / Datagram |
| 3. Network | **Internet** | IPv4, IPv6, ICMP, BGP Routers | Packet |
| 2. Data Link / 1. Physical | **Link** | Ethernet, Wi-Fi, ARP, Switches | Frame / Bits |

```mermaid
flowchart LR
    App["L7 HTTP Payload"] --> TCP["L4 TCP Header (Src/Dst Port)"]
    TCP --> IP["L3 IP Header (Src/Dst IP)"]
    IP --> Eth["L2 Ethernet Frame (MAC)"]
    Eth --> Wire["L1 Wire / Fiber"]
```

## CIDR Subnetting & Private Ranges (RFC 1918)

A CIDR block like `10.0.1.0/24` fixes the leading **24 bits** as the network prefix, leaving $32 - 24 = 8$ host bits ($2^8 = 256$ total addresses; cloud VPCs typically reserve 5 addresses, leaving 251 usable IPs). Common private CIDRs: `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`.

## NAT & Conntrack Essentials

A **NAT Gateway** translates private pod/VM IPs (`10.0.1.42:54321`) to its public elastic IP (`203.0.113.5:54321`) using an in-memory **conntrack** table so return packets route back to the right private host.

## Recommended Sources

- [GeeksforGeeks — Computer Network Tutorials & OSI Model](https://www.geeksforgeeks.org/computer-network-tutorials/)
- [Cloudflare Learning Center — What Is NAT & IP Addressing](https://www.cloudflare.com/learning/network-layer/what-is-the-network-layer/)

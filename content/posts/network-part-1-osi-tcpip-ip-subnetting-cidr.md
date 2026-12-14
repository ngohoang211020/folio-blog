---
title: "Computer Networking Essentials (Part 1): OSI vs TCP/IP, IP Addressing, CIDR & NAT"
excerpt: "How data gets wrapped across OSI & TCP/IP layers, how to read CIDR subnet masks, and how NAT maps private VPC IPs to the public internet."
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
> **TL;DR:** Every request wraps its payload in layers. First a TCP segment, then an IP packet, then an Ethernet frame (`L7 -> L4 -> L3 -> L2`). **CIDR** splits IP ranges into blocks. **NAT** maps private subnets to public gateways.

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

Take a CIDR block like `10.0.1.0/24`. The first **24 bits** are fixed. They are the network prefix. That leaves $32 - 24 = 8$ bits for hosts. So you get $2^8 = 256$ addresses in total. Cloud VPCs usually reserve 5 of them, so you can use 251 IPs. These are the common private CIDRs: `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`.

## NAT & Conntrack Essentials

A **NAT Gateway** turns a private pod or VM IP (`10.0.1.42:54321`) into its own public elastic IP (`203.0.113.5:54321`). It keeps an in-memory **conntrack** (connection tracking) table. This table remembers each mapping. So when reply packets come back, the gateway sends them to the right private host.

## Recommended Sources

- [GeeksforGeeks — Computer Network Tutorials & OSI Model](https://www.geeksforgeeks.org/computer-network-tutorials/)
- [Cloudflare Learning Center — What Is NAT & IP Addressing](https://www.cloudflare.com/learning/network-layer/what-is-the-network-layer/)

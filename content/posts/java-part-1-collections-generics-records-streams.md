---
title: "Java & Spring Boot Mastery (Part 1): Collections Internals, Records, Sealed Types & Streams"
excerpt: "How HashMap treeification, ArrayList growth, and ConcurrentHashMap work inside, plus modern Java 17/21 Records, Sealed classes, and Streams."
category: "java"
tags:
  - java
  - collections
  - hashmap
  - records
  - streams
status: "published"
series: "Java & Spring Boot Mastery"
part: 1
createdAt: "2026-12-03T08:00:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Know how Java collections work inside. A `HashMap` bin turns into a red-black tree at 8 entries. `ConcurrentHashMap` uses CAS plus per-bin locks. Model immutable data with `record` plus `sealed interface`. And skip Streams when tight loops or checked exceptions make the code harder to read.

## Collection Internals Every Senior Java Dev Knows

| Class | Backing Structure | Key Growth / Concurrency Mechanism | Pitfall |
| :--- | :--- | :--- | :--- |
| **`ArrayList`** | A contiguous `Object[]` | Grows by `1.5x` (`old + (old >> 1)`) | Pre-size it with `new ArrayList<>(n)` when you know the size |
| **`HashMap`** | A bucket array plus linked lists or trees | Resizes `2x` at a `0.75` load factor; **turns a bin into a Red-Black Tree at >= 8** | If a key changes and breaks `equals`/`hashCode`, you lose that entry |
| **`ConcurrentHashMap`** | CAS plus `synchronized` on each bucket head | Reads need no lock (`volatile`); writes lock only one bin | Never allows `null` keys or values |
| **`ArrayDeque`** | A circular `Object[]` | Doubles its capacity (`2x`) | Faster than `LinkedList` for both stacks and queues |

```mermaid
flowchart LR
    Put["map.put(k, v)"] --> Hash["Hash & Bucket Index"]
    Hash --> Bin{"Bucket Chain Length >= 8?"}
    Bin -- "No" --> List["Append Linked Node O(1) avg"]
    Bin -- "Yes (Table >= 64)" --> Tree["Treeify to Red-Black Tree O(log n) worst"]
```

## Modern Java 17/21 Algebraic Data Types (`record` + `sealed`)

Combine a `sealed interface` with `record` types and a Java 21 pattern-matching `switch`. Now the compiler checks that you handled every case of your domain model:

```java
public sealed interface PaymentResult permits PaymentResult.Approved, PaymentResult.Declined {
    record Approved(String authCode, long capturedCents) implements PaymentResult {}
    record Declined(String reasonCode, boolean retryable) implements PaymentResult {}
}

public String summarize(PaymentResult result) {
    return switch (result) {
        case PaymentResult.Approved a -> "Captured " + a.capturedCents() + " (" + a.authCode() + ")";
        case PaymentResult.Declined d -> d.retryable() ? "Retry: " + d.reasonCode() : "Failed: " + d.reasonCode();
    };
}
```

## Recommended Sources

- [Baeldung — Java HashMap & Collections Internals](https://www.baeldung.com/java-hashmap)
- [OpenJDK JEPs — Records & Sealed Classes](https://openjdk.org/projects/jdk/)

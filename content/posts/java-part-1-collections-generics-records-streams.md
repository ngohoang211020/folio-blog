---
title: "Java & Spring Boot Mastery (Part 1): Collections Internals, Records, Sealed Types & Streams"
excerpt: "How HashMap treeification, ArrayList growth, and ConcurrentHashMap work under the hood, plus modern Java 17/21 Records, Sealed classes, and Streams."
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
> **TL;DR:** Know your Java collection internals (`HashMap` bins -> red-black trees at 8, `ConcurrentHashMap` CAS + bin locks), model immutable data with `record` + `sealed interface`, and avoid Streams when tight loops or checked exceptions hurt clarity.

## Collection Internals Every Senior Java Dev Knows

| Class | Backing Structure | Key Growth / Concurrency Mechanism | Pitfall |
| :--- | :--- | :--- | :--- |
| **`ArrayList`** | Contiguous `Object[]` | Grows `1.5x` (`old + (old >> 1)`) | Pre-size `new ArrayList<>(n)` when size known |
| **`HashMap`** | Bucket array + linked list / tree | Resizes `2x` at `0.75` load; **treeifies bin to Red-Black Tree at >= 8** | Mutable keys breaking `equals`/`hashCode` lose entries! |
| **`ConcurrentHashMap`** | CAS + `synchronized` per bucket head | Lock-free reads (`volatile`); fine-grained bin locks on writes | Never allows `null` keys or values |
| **`ArrayDeque`** | Circular `Object[]` | Doubles capacity (`2x`) | Faster than `LinkedList` for both stacks and queues |

```mermaid
flowchart LR
    Put["map.put(k, v)"] --> Hash["Hash & Bucket Index"]
    Hash --> Bin{"Bucket Chain Length >= 8?"}
    Bin -- "No" --> List["Append Linked Node O(1) avg"]
    Bin -- "Yes (Table >= 64)" --> Tree["Treeify to Red-Black Tree O(log n) worst"]
```

## Modern Java 17/21 Algebraic Data Types (`record` + `sealed`)

Pair `sealed interface` with `record` and Java 21 pattern-matching `switch` for compiler-verified exhaustive domain modeling:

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

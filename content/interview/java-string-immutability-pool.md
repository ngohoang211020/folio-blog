---
title: Why is String immutable, and what are the String pool and compact strings?
topic: core-java
kind: concept
difficulty: easy
tags: [string, memory, string-pool, compact-strings, interning, gc]
order: 60
spokenAnswer: >-
  String is immutable for a few connected reasons. The first is security. Strings carry class names, file paths, URLs,
  SQL and credentials. If a string could change after it passed a permission or validation check, you would get time of
  check to time of use bugs. The second is thread safety. An immutable string can be shared between threads without
  any synchronization. The third is performance. Immutability lets the JVM cache the hash code inside the string, which
  makes strings great HashMap keys. It also lets the JVM share one instance between many references through the string
  pool. Literals and compile time constants go into that pool automatically. Since Java 7, the pool lives on the normal
  heap, so it is garbage collected. New String always creates a separate object. That is why I always compare with
  equals and never with double equals. Since Java 9, compact strings store text that fits in Latin-1 as one byte per
  character, in a byte array with a coder flag. They fall back to UTF-16 only when needed. That roughly halves string
  memory for typical Western text. Since Java 9, concatenation with plus compiles to an invokedynamic call to
  StringConcatFactory. So simple concatenation is fine, but inside loops I still use StringBuilder. And when a heap is
  full of duplicate strings, I can turn on G1 string deduplication.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

`String` is a `final` class. It wraps a private `final byte[]` that is never exposed or changed. That one decision gives you **security** (values can't change after validation), **thread safety** (free sharing), **hash caching** (fast map keys), and **sharing** (the string pool, substring-free reuse, deduplication). Since Java 9, **compact strings** use 1 byte per char for Latin-1 text. And `+` concatenation is generated at runtime through `invokedynamic`.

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

Memory (64-bit HotSpot, compressed oops): a `String` object header plus its fields is about 24 bytes. Then add the `byte[]`, which has its own header of about 16 bytes. So `"hello"` costs roughly 24 + 16 + 5 (padded to 24), which is about 48 bytes. Before Java 9, strings used a `char[]`. The same string needed 10 bytes of character data instead of 5.

## Why immutability: the four arguments

| Reason | What could happen if String were mutable |
|---|---|
| Security | `checkPermission(path)` passes, then another reference changes `path` to `/etc/shadow` before `open(path)` |
| Class loading | `Class.forName(name)` validated `name`, then it changes to load an attacker's class |
| Hash-based collections | Change a key in a `HashMap`, and the entry is lost in the wrong bucket |
| Thread safety | Every shared string would need defensive copies or locks |
| Caching hash | Safe only because the content can never change; the `hash` field is a harmless race |

The cached `hash` is not final, but `String` is still thread-safe. Two threads racing to compute it write the same value. And an `int` write is atomic.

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

- Every string **literal** and compile-time constant expression (`"a" + "b"`, `final` constants) is interned. Identical literals across all classes share one instance.
- `new String("order")` always creates a new object. In modern JDKs it shares the backing array, but the identity is different.
- `intern()` returns the canonical pooled instance. If it is not in the pool yet, it adds it.
- Since **Java 7**, pooled strings live on the regular heap, and the GC can collect them. In Java 6 they lived in PermGen. That was a classic source of `OutOfMemoryError: PermGen space`.
- The pool itself is a hashtable in native memory (`StringTable`). You can tune its initial size with `-XX:StringTableSize`. Recent JDKs default to about 65,536 buckets and can also grow the table concurrently. `jcmd <pid> VM.stringtable` shows statistics.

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

Rarely. It can save memory when you have millions of repeated values (country codes, or status strings parsed from a feed). But each lookup hits a native hashtable, and it has contention under high concurrency. A deduplicator based on `ConcurrentHashMap<String,String>`, or just G1 string deduplication, is usually better.

## Compact strings (JEP 254, Java 9)

```mermaid
flowchart TD
    A[new String from chars] --> B{all chars below U+0100?}
    B -- yes --> C["coder = LATIN1, 1 byte per char"]
    B -- no --> D["coder = UTF16, 2 bytes per char"]
    C --> E[methods dispatch on coder]
    D --> E
```

- Most strings in typical backend apps (JSON keys, identifiers, English text, URLs) are pure Latin-1. So they use **half the memory** they used in Java 8.
- Each method branches on `coder`. Hot operations (`equals`, `indexOf`, `compareTo`) have intrinsics. So performance generally got better.
- A single non-Latin-1 char (an emoji, Vietnamese diacritics like "ơ", Chinese) makes the whole string UTF-16.
- You can turn it off with `-XX:-CompactStrings`. Almost nobody should do that.

## Concatenation (JEP 280, Java 9)

```java
String msg = "Order " + id + " failed for " + user;  // javac emits invokedynamic
```

`javac` no longer hard-codes `StringBuilder` chains. It emits an `invokedynamic` to `StringConcatFactory.makeConcatWithConstants`. At runtime, the JVM generates an optimized strategy. It computes the exact length up front and copies straight into one byte array. So simple concatenation is fast and easy to read.

In loops, though, each iteration still creates a new string and copies everything so far. That is O(n²).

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

Before Java 7u6, `substring` shared the parent's `char[]` with an offset. So if you took a 10-char substring of a 10 MB HTTP body, the whole 10 MB stayed alive. Since 7u6, `substring` copies the range. It is a good interview story about the trade-off between sharing and retention.

## G1 string deduplication

`-XX:+UseStringDeduplication` makes the GC find strings with the same content. It points them to **one shared backing array**. It works with G1 since Java 8u20, and also with Shenandoah, ZGC, Parallel, and Serial since JDK 18. It does not merge the `String` objects themselves, so identity is kept. It only processes strings that survived a few collections. Use it when heap dumps show `byte[]` from duplicate strings as a top consumer. Check it with `-Xlog:stringdedup*=debug`.

## Comparison: String vs StringBuilder vs StringBuffer

| | String | StringBuilder | StringBuffer |
|---|---|---|---|
| Mutability | immutable | mutable | mutable |
| Thread-safe | yes (immutable) | no | yes, synchronized methods |
| Typical use | values, keys, constants | building text in one thread | legacy; rarely needed |

## Production story

An ingestion service parsed CSV feeds with tens of millions of rows. Every row held strings like `"VN"`, `"ACTIVE"`, `"VND"`. A heap dump in Eclipse MAT showed that over half the old generation was `byte[]` from duplicate strings. Two changes fixed it. First, the low-cardinality columns were canonicalized through a small `Map<String,String>` at parse time. Second, string deduplication was turned on for the rest. Old-gen occupancy after GC dropped by roughly 40%, and full GCs went away.

## Common follow-ups

- **"How many objects does `new String("a")` create?"** Up to two. One is the literal `"a"` in the pool, created when the class's constant is resolved, if it isn't there yet. The other is the new `String` object on the heap.
- **"Why `char[]` for passwords?"** You can zero a `char[]` after use. A `String` stays in memory until GC, and it may be interned or copied. In practice, frameworks often hand you a String anyway. So this is defense in depth.
- **"Is `switch` on strings efficient?"** It compiles to a `hashCode` switch plus `equals` checks.
- **"`String.valueOf(null)`?"** It can pick the `char[]` overload and throw an NPE. `String.valueOf((Object) null)` returns `"null"`.
- **"Text blocks?"** Java 15 `"""` literals are regular `String`s. They are interned like other literals.

## Pitfalls

- Comparing strings with `==`.
- Using `+=` in loops to build large strings.
- `String.format` in hot paths (the parsing is slow). Use concatenation or a logger's parameterized messages.
- Calling `intern()` on unbounded, user-controlled input.
- Logging with `log.debug("x=" + expensive())` instead of `log.debug("x={}", value)`.
- Assuming `toUpperCase()`/`toLowerCase()` without a `Locale` is safe (the Turkish dotless i problem). Use `Locale.ROOT`.

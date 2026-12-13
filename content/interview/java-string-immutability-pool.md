---
title: Why is String immutable, and what are the String pool and compact strings?
topic: core-java
kind: concept
difficulty: easy
tags: [string, memory]
order: 60
spokenAnswer: >-
  String is immutable for security, thread safety and caching. Strings are used as class names, file paths, URLs and
  map keys, so if they could change after a check, you'd get security bugs and broken hash maps. Immutability also
  lets the JVM cache the hash code and share instances in the string pool, which lives on the heap since Java 7.
  Literals are interned automatically, new String always creates a new object. Since Java 9, compact strings store
  Latin-1 text in a byte array with one byte per char, which roughly halves memory for most text. For building strings
  in loops I use StringBuilder, though simple concatenation is optimized with invokedynamic since Java 9.
createdAt: 2026-12-13T00:00:00.000Z
---

- **Immutability benefits:** safe as `HashMap` keys (hash cached), thread-safe sharing, security (class loading, paths), pooling.
- **String pool:** literals and `intern()` results; on the heap since Java 7 (GC-able). `"a" == "a"` is true; `new String("a") == "a"` is false → always use `equals`.
- **Compact strings (Java 9, JEP 254):** `byte[] value` + `coder` (LATIN1/UTF16).
- **Concatenation:** `javac` emits `invokedynamic` → `StringConcatFactory` (Java 9+); still use `StringBuilder` inside loops.
- **G1 string deduplication** (`-XX:+UseStringDeduplication`) dedups backing arrays of long-lived strings.
- Passwords: prefer `char[]` so they can be zeroed (strings linger in the heap until GC).

---
title: What is the equals/hashCode contract and what breaks if you violate it?
topic: core-java
kind: concept
difficulty: easy
tags: [object, collections]
order: 20
spokenAnswer: >-
  If two objects are equal according to equals, they must return the same hashCode. The reverse is not required,
  unequal objects may collide. equals must be reflexive, symmetric, transitive, consistent, and return false for null.
  If I override equals but not hashCode, hash-based collections break: I can put an object in a HashSet and then
  contains returns false for an equal instance because it looks in a different bucket. In practice I use records
  or generate both methods from the same immutable fields, and for JPA entities I base equality on a business key
  or the id with care, never on mutable fields.
createdAt: 2026-12-13T00:00:00.000Z
---

## The contract

1. `a.equals(b)` ⇒ `a.hashCode() == b.hashCode()`.
2. `equals` is reflexive, symmetric, transitive, consistent; `x.equals(null) == false`.
3. Same hash does **not** imply equal (collisions are fine).

## What breaks

```java
class Point { int x, y; /* equals overridden, hashCode NOT */ }

Set<Point> set = new HashSet<>();
set.add(new Point(1, 2));
set.contains(new Point(1, 2)); // false — different identity hash → different bucket
```

- Symmetry violations with inheritance (`ColorPoint extends Point`) → prefer composition, or `getClass()` checks.
- Mutable fields in `hashCode` → object "disappears" from a `HashSet` after mutation.

## Modern approach

```java
record Point(int x, int y) {} // equals/hashCode/toString generated from components
```

**JPA entities:** don't use generated `@Id` alone when entities may be compared before persist; use a natural/business key or a UUID assigned at construction, and keep `hashCode` stable (e.g. `getClass().hashCode()`).

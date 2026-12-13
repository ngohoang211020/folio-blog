---
title: What is the equals/hashCode contract and what breaks if you violate it?
topic: core-java
kind: concept
difficulty: easy
tags: [object, collections, equals, hashcode, records, jpa]
order: 20
spokenAnswer: >-
  The core rule is that if two objects are equal according to equals, they must return the same hashCode. The reverse
  is not required, unequal objects are allowed to collide, it just costs performance. equals itself must be
  reflexive, symmetric, transitive, consistent over time, and return false for null. The classic break is overriding
  equals but not hashCode: I put a Point into a HashSet, then ask contains with an equal Point and get false, because
  the second instance has a different identity hash and the set looks in the wrong bucket, so it never even calls
  equals. The second classic break is using mutable fields in hashCode: if I change a field after putting the object
  in a HashSet, the entry is stranded in the old bucket and I can neither find it nor remove it, which is also a
  memory leak. Inheritance is the third trap, because a subclass that adds a field cannot keep equals symmetric, so I
  prefer composition or final classes. In modern Java I use records for value types, which generate both methods from
  the same components. For JPA entities I either use a business key or an id assigned at construction, or, with
  generated ids, compare by id and return a constant hashCode per class so the hash never changes after persist.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

`equals` defines **logical identity**; `hashCode` is a **fast pre-filter** that hash-based collections use to decide which bucket to search. If equal objects can produce different hashes, `HashMap`, `HashSet`, `ConcurrentHashMap` and caches silently lose entries. Generate both from the **same, immutable** fields, prefer records for value objects, and be deliberate with JPA entities and inheritance.

## The contract (from `Object` javadoc, paraphrased)

**equals** must be:

| Property | Meaning | Typical violation |
|---|---|---|
| Reflexive | `x.equals(x)` is true | rare, e.g. comparing a `NaN` field with `==` |
| Symmetric | `x.equals(y) == y.equals(x)` | subclass adds a field, or comparing with a different type (`CaseInsensitiveString` vs `String`) |
| Transitive | `x=y` and `y=z` implies `x=z` | mixed-type equality across a hierarchy |
| Consistent | repeated calls give the same result if nothing used in equals changed | equality based on network lookups or time |
| Null-safe | `x.equals(null)` is false | throwing NPE |

**hashCode** must:

1. Return the same value on repeated calls while the fields used by `equals` are unchanged.
2. Return equal values for equal objects.
3. Not *need* to differ for unequal objects, but should, for performance.

## Why hashCode matters: how a lookup works

```mermaid
flowchart TD
    A["set.contains(p)"] --> B["h = p.hashCode()"]
    B --> C["bucket = (n - 1) AND spread(h)"]
    C --> D{bucket empty?}
    D -- yes --> F[return false]
    D -- no --> E["for each node: node.hash == h AND (same ref OR node.key.equals(p))"]
    E -- match --> T[return true]
    E -- none --> F
```

`HashMap` compares the **stored hash** first and only calls `equals` when hashes match. So if `hashCode` is wrong, `equals` is never even consulted.

## Break #1: equals without hashCode

```java
final class Point {
    final int x, y;
    Point(int x, int y) { this.x = x; this.y = y; }
    @Override public boolean equals(Object o) {
        return o instanceof Point p && p.x == x && p.y == y;
    }
    // hashCode NOT overridden -> Object.hashCode (identity based)
}

Set<Point> set = new HashSet<>();
set.add(new Point(1, 2));
set.contains(new Point(1, 2)); // false (almost always): different identity hash, different bucket
```

It is "almost always" because two identity hashes can collide by chance, which makes the bug intermittent and even harder to diagnose. The same issue hits `Map` keys, `distinct()` in streams, `Collectors.groupingBy` and caches like Caffeine.

## Break #2: mutable fields in hashCode

```java
var key = new MutablePoint(1, 2);
Set<MutablePoint> s = new HashSet<>(Set.of(key));
key.x = 99;              // hashCode changes
s.contains(key);         // false: searched in the new bucket
s.remove(key);           // false: cannot remove it either -> memory leak
s.size();                // still 1
```

Rule: fields used in `hashCode` must not change while the object is inside a hash-based collection. The simplest way to guarantee it is immutability.

## Break #3: inheritance and symmetry

```java
class Point { int x, y; /* equals via instanceof Point */ }
class ColorPoint extends Point { Color c; /* equals via instanceof ColorPoint, compares c */ }

Point p = new Point(1, 2);
ColorPoint cp = new ColorPoint(1, 2, RED);
p.equals(cp);  // true  (cp is a Point)
cp.equals(p);  // false (p is not a ColorPoint) -> symmetry broken
```

There is no way to extend an instantiable class, add a value component, and keep the contract (Effective Java's point). Options:

| Approach | Effect | Trade-off |
|---|---|---|
| `getClass() != o.getClass()` | Only exact same class can be equal | Breaks Liskov: a harmless subclass (or a Hibernate proxy!) is never equal |
| `instanceof` + `final` class | Clean and symmetric | No subclassing |
| Composition (`ColorPoint` *has a* `Point`) | Recommended | A bit more code |
| `canEqual` pattern (Scala style) | Allows controlled subclass equality | Rarely worth it in Java |

## Writing them correctly

### Records (Java 16+): the default for value types

```java
public record Point(int x, int y) {}  // equals, hashCode, toString from components
```

Record `equals` compares each component (primitives by `==` semantics with special handling for floating point via `Float.compare`/`Double.compare`, references via `Objects.equals`). Note records are shallowly immutable: a `List` component can still be mutated and change the hash, so copy it with `List.copyOf` in the compact constructor.

### Hand-written class

```java
public final class Money {
    private final BigDecimal amount;
    private final Currency currency;

    public Money(BigDecimal amount, Currency currency) {
        // normalize so 10.0 and 10.00 are equal, since BigDecimal.equals compares scale too
        this.amount = amount.stripTrailingZeros();
        this.currency = Objects.requireNonNull(currency);
    }

    @Override public boolean equals(Object o) {
        if (this == o) return true;                    // fast path
        if (!(o instanceof Money m)) return false;      // also handles null
        return amount.equals(m.amount) && currency.equals(m.currency);
    }

    @Override public int hashCode() {
        return Objects.hash(amount, currency);          // same fields as equals
    }
}
```

`Objects.hash` allocates a varargs array; in a hot path write `31 * amount.hashCode() + currency.hashCode()` instead. The multiplier 31 is an odd prime that the JIT can turn into `(h << 5) - h`.

## JPA entities: the hard case

Entities have identity that changes over the lifecycle: before `persist` a `@GeneratedValue` id is `null`; after it is set. Hibernate may also hand you a **proxy subclass**.

| Strategy | equals | hashCode | Notes |
|---|---|---|---|
| Natural / business key (ISBN, email) | compare key | hash of key | Best if a truly immutable key exists |
| UUID assigned in the constructor | compare id | hash of id | Stable from birth; good default in new systems (UUIDv7 for index locality) |
| Generated id | `id != null && id.equals(other.id)` | constant, e.g. `getClass().hashCode()` | Hash never changes, but all entities of a type share a bucket in a set |
| Default `Object` identity | identity | identity | Works within one persistence context only |

```java
@Entity
public class Order {
    @Id @GeneratedValue Long id;

    @Override public boolean equals(Object o) {
        if (this == o) return true;
        if (!(o instanceof Order other)) return false;   // instanceof, so proxies still match
        return id != null && id.equals(other.getId());   // use getter: proxy fields may be empty
    }
    @Override public int hashCode() { return Order.class.hashCode(); } // stable across persist
}
```

Never put lazy associations in `equals`, `hashCode` or `toString`: you trigger lazy loading or `LazyInitializationException`, and bidirectional relations cause infinite recursion (Lombok `@Data` on entities is a famous source).

## Production story

A pricing service cached computed quotes in a `ConcurrentHashMap<QuoteKey, Quote>`. `QuoteKey` was a Lombok `@Data` class, and a later change reused the key object and set a `timestamp` field on it after insertion. Hit rate dropped to near zero and the map kept growing because the old entries were stranded in buckets nobody could reach. Heap grew until the pod was OOM-killed every few hours. A heap dump showed millions of `QuoteKey` instances retained by the map. The fix: turn `QuoteKey` into a record without the timestamp, plus a bounded Caffeine cache instead of a raw map. Lesson: mutable keys are both a correctness bug and a memory leak.

## Common follow-ups

- **"Is it OK if all objects return the same hashCode?"** It is legal but every lookup degrades into a scan of one bucket. Since Java 8 a large bucket becomes a red-black tree, which helps only if keys are `Comparable`.
- **"Why compare hashes before equals in HashMap?"** Integer comparison is cheap; `equals` can be expensive (strings, deep objects).
- **"What does `Object.hashCode` return?"** An identity hash generated lazily and stored in the object header (HotSpot uses a thread-local random scheme by default), not the memory address.
- **"equals for arrays?"** Arrays inherit identity equality; use `Arrays.equals` / `Arrays.hashCode`. A record with an array component also compares by reference.
- **"compareTo consistent with equals?"** `TreeSet`/`TreeMap` use `compareTo`, not `equals`. `BigDecimal` is the classic inconsistency: `new BigDecimal("1.0")` and `"1.00"` are not equal but compare as 0, so a `HashSet` holds two and a `TreeSet` holds one.

## Pitfalls

- Overriding `equals(Point p)` instead of `equals(Object o)`: that is an overload, not an override. Always use `@Override`.
- Different field sets in `equals` and `hashCode`.
- Using mutable or lazily loaded fields.
- Including floating-point fields with `==` (NaN, -0.0); use `Double.compare`.
- Lombok `@Data` / `@EqualsAndHashCode` on JPA entities.
- Relying on `hashCode` for anything persistent; it is not stable across JVM runs for most classes.

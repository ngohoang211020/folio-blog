---
title: What is the equals/hashCode contract and what breaks if you violate it?
topic: core-java
kind: concept
difficulty: easy
tags: [object, collections, equals, hashcode, records, jpa]
order: 20
spokenAnswer: >-
  The core rule is this. If two objects are equal according to equals, they must return the same hashCode. The reverse
  is not required. Unequal objects may collide. It just costs performance. Equals itself must be reflexive, symmetric,
  transitive, and consistent over time, and it must return false for null. The classic break is overriding equals but
  not hashCode. I put a Point into a HashSet. Then I call contains with an equal Point and get false. The second
  instance has a different identity hash, so the set looks in the wrong bucket. It never even calls equals. The second
  classic break is using mutable fields in hashCode. If I change a field after putting the object in a HashSet, the
  entry is stuck in the old bucket. I can't find it and I can't remove it. That is also a memory leak. Inheritance is
  the third trap. A subclass that adds a field can't keep equals symmetric. So I prefer composition or final classes. In
  modern Java I use records for value types. They generate both methods from the same components. For JPA entities, I
  use a business key or an id assigned at construction. With generated ids, I compare by id and return a constant
  hashCode per class. That way the hash never changes after persist.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

`equals` defines **logical identity**. `hashCode` is a **fast pre-filter**. Hash-based collections use it to decide which bucket to search. If equal objects can produce different hashes, `HashMap`, `HashSet`, `ConcurrentHashMap`, and caches silently lose entries. Build both methods from the **same, immutable** fields. Prefer records for value objects. And be careful with JPA entities and inheritance.

## The contract (from `Object` javadoc, in our words)

**equals** must be:

| Property | Meaning | Typical violation |
|---|---|---|
| Reflexive | `x.equals(x)` is true | rare, e.g. comparing a `NaN` field with `==` |
| Symmetric | `x.equals(y) == y.equals(x)` | a subclass adds a field, or you compare with a different type (`CaseInsensitiveString` vs `String`) |
| Transitive | `x=y` and `y=z` means `x=z` | mixed-type equality across a hierarchy |
| Consistent | repeated calls give the same result if nothing used in equals changed | equality based on network lookups or time |
| Null-safe | `x.equals(null)` is false | throwing NPE |

**hashCode** must:

1. Return the same value on repeated calls, as long as the fields used by `equals` don't change.
2. Return equal values for equal objects.
3. It doesn't *have to* differ for unequal objects. But it should, for performance.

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

`HashMap` compares the **stored hash** first. It only calls `equals` when the hashes match. So if `hashCode` is wrong, `equals` never even gets a chance.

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

Why "almost always"? Two identity hashes can collide by chance. That makes the bug come and go, so it is even harder to find. The same problem hits `Map` keys, `distinct()` in streams, `Collectors.groupingBy`, and caches like Caffeine.

## Break #2: mutable fields in hashCode

```java
var key = new MutablePoint(1, 2);
Set<MutablePoint> s = new HashSet<>(Set.of(key));
key.x = 99;              // hashCode changes
s.contains(key);         // false: searched in the new bucket
s.remove(key);           // false: cannot remove it either -> memory leak
s.size();                // still 1
```

The rule: fields used in `hashCode` must not change while the object is inside a hash-based collection. The simplest way to guarantee this is immutability.

## Break #3: inheritance and symmetry

```java
class Point { int x, y; /* equals via instanceof Point */ }
class ColorPoint extends Point { Color c; /* equals via instanceof ColorPoint, compares c */ }

Point p = new Point(1, 2);
ColorPoint cp = new ColorPoint(1, 2, RED);
p.equals(cp);  // true  (cp is a Point)
cp.equals(p);  // false (p is not a ColorPoint) -> symmetry broken
```

You can't extend a class you can instantiate, add a value field, and still keep the contract. That is a point from Effective Java. Your options:

| Approach | Effect | Trade-off |
|---|---|---|
| `getClass() != o.getClass()` | Only the exact same class can be equal | Breaks Liskov: a harmless subclass (or a Hibernate proxy!) is never equal |
| `instanceof` + `final` class | Clean and symmetric | No subclassing |
| Composition (`ColorPoint` *has a* `Point`) | Recommended | A bit more code |
| `canEqual` pattern (Scala style) | Allows controlled subclass equality | Rarely worth it in Java |

## Writing them correctly

### Records (Java 16+): the default for value types

```java
public record Point(int x, int y) {}  // equals, hashCode, toString from components
```

Record `equals` compares each component. Primitives use `==` semantics, with special handling for floating point through `Float.compare`/`Double.compare`. References use `Objects.equals`. Note that records are only shallowly immutable. A `List` component can still change and change the hash. So copy it with `List.copyOf` in the compact constructor.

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

`Objects.hash` allocates a varargs array. In a hot path, write `31 * amount.hashCode() + currency.hashCode()` instead. The multiplier 31 is an odd prime, and the JIT can turn it into `(h << 5) - h`.

## JPA entities: the hard case

An entity's identity changes during its lifecycle. Before `persist`, a `@GeneratedValue` id is `null`. After it, the id is set. Hibernate may also give you a **proxy subclass**.

| Strategy | equals | hashCode | Notes |
|---|---|---|---|
| Natural / business key (ISBN, email) | compare key | hash of key | Best if a truly immutable key exists |
| UUID assigned in the constructor | compare id | hash of id | Stable from birth; a good default in new systems (UUIDv7 for index locality) |
| Generated id | `id != null && id.equals(other.id)` | constant, e.g. `getClass().hashCode()` | The hash never changes, but all entities of a type share one bucket in a set |
| Default `Object` identity | identity | identity | Works only within one persistence context |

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

Never put lazy associations in `equals`, `hashCode`, or `toString`. You trigger lazy loading or a `LazyInitializationException`. And bidirectional relations cause infinite recursion. Lombok `@Data` on entities is a famous source of this.

## Production story

A pricing service cached computed quotes in a `ConcurrentHashMap<QuoteKey, Quote>`. `QuoteKey` was a Lombok `@Data` class. A later change reused the key object and set a `timestamp` field on it after insertion. The hit rate dropped to near zero. The map kept growing, because the old entries were stuck in buckets nobody could reach. The heap grew until the pod was OOM-killed every few hours. A heap dump showed millions of `QuoteKey` instances held by the map. The fix had two parts. `QuoteKey` became a record without the timestamp. And a bounded Caffeine cache replaced the raw map. The lesson: mutable keys are both a correctness bug and a memory leak.

## Common follow-ups

- **"Is it OK if all objects return the same hashCode?"** It is legal. But every lookup turns into a scan of one bucket. Since Java 8, a large bucket becomes a red-black tree. That only helps if the keys are `Comparable`.
- **"Why compare hashes before equals in HashMap?"** Comparing integers is cheap. `equals` can be expensive (strings, deep objects).
- **"What does `Object.hashCode` return?"** An identity hash. It is created lazily and stored in the object header (HotSpot uses a thread-local random scheme by default). It is not the memory address.
- **"equals for arrays?"** Arrays inherit identity equality. Use `Arrays.equals` / `Arrays.hashCode`. A record with an array component also compares it by reference.
- **"compareTo consistent with equals?"** `TreeSet`/`TreeMap` use `compareTo`, not `equals`. `BigDecimal` is the classic mismatch. `new BigDecimal("1.0")` and `"1.00"` are not equal, but they compare as 0. So a `HashSet` holds two, and a `TreeSet` holds one.

## Pitfalls

- Writing `equals(Point p)` instead of `equals(Object o)`. That is an overload, not an override. Always use `@Override`.
- Different sets of fields in `equals` and `hashCode`.
- Using mutable or lazily loaded fields.
- Comparing floating-point fields with `==` (NaN, -0.0). Use `Double.compare`.
- Lombok `@Data` / `@EqualsAndHashCode` on JPA entities.
- Relying on `hashCode` for anything persistent. For most classes, it is not stable across JVM runs.

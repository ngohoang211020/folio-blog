import type { PlaygroundSpec } from "../types";

const spec: PlaygroundSpec = {
  slug: "lc-lru-cache",
  className: "LRUCache",
  starter: `class LRUCache {

    public LRUCache(int capacity) {
        // TODO: set up your data structures
    }

    public int get(int key) {
        // TODO: return the value (and mark key as recently used), or -1
        return -1;
    }

    public void put(int key, int value) {
        // TODO: insert or update; evict the least recently used key when over capacity
    }
}
`,
  solution: `class LRUCache {
    private static final class Node {
        int key, val;
        Node prev, next;
        Node(int key, int val) { this.key = key; this.val = val; }
    }

    private final int capacity;
    private final Map<Integer, Node> map = new HashMap<>();
    private final Node head = new Node(0, 0); // sentinel: most recent is head.next
    private final Node tail = new Node(0, 0); // sentinel: least recent is tail.prev

    public LRUCache(int capacity) {
        this.capacity = capacity;
        head.next = tail;
        tail.prev = head;
    }

    public int get(int key) {
        Node n = map.get(key);
        if (n == null) return -1;
        unlink(n);
        addFront(n);
        return n.val;
    }

    public void put(int key, int value) {
        Node n = map.get(key);
        if (n != null) {
            n.val = value;
            unlink(n);
            addFront(n);
            return;
        }
        n = new Node(key, value);
        map.put(key, n);
        addFront(n);
        if (map.size() > capacity) {
            Node lru = tail.prev;
            unlink(lru);
            map.remove(lru.key);
        }
    }

    private void unlink(Node n) {
        n.prev.next = n.next;
        n.next.prev = n.prev;
    }

    private void addFront(Node n) {
        n.next = head.next;
        n.prev = head;
        head.next.prev = n;
        head.next = n;
    }
}
`,
  cases: [
    {
      input:
        '["LRUCache","put","put","get","put","get","put","get","get","get"]\n[[2],[1,1],[2,2],[1],[3,3],[2],[4,4],[1],[3],[4]]',
      run: `List<Object> out = new ArrayList<>();
LRUCache c = new LRUCache(2); out.add(null);
c.put(1, 1); out.add(null);
c.put(2, 2); out.add(null);
out.add(c.get(1));
c.put(3, 3); out.add(null);
out.add(c.get(2));
c.put(4, 4); out.add(null);
out.add(c.get(1));
out.add(c.get(3));
out.add(c.get(4));
return out;`,
      expected: "H.listOf((Object) null, null, null, 1, null, -1, null, -1, 3, 4)",
    },
    {
      input: '["LRUCache","put","get","put","get","get"]\n[[1],[2,1],[2],[3,2],[2],[3]]',
      run: `List<Object> out = new ArrayList<>();
LRUCache c = new LRUCache(1); out.add(null);
c.put(2, 1); out.add(null);
out.add(c.get(2));
c.put(3, 2); out.add(null);
out.add(c.get(2));
out.add(c.get(3));
return out;`,
      expected: "H.listOf((Object) null, null, 1, null, -1, 2)",
    },
    {
      input: '["LRUCache","get","put","get"]\n[[2],[1],[1,1],[1]]',
      run: `List<Object> out = new ArrayList<>();
LRUCache c = new LRUCache(2); out.add(null);
out.add(c.get(1));
c.put(1, 1); out.add(null);
out.add(c.get(1));
return out;`,
      expected: "H.listOf((Object) null, -1, null, 1)",
    },
    {
      input:
        '["LRUCache","put","put","get","put","put","get"]\n[[2],[2,1],[2,2],[2],[1,1],[4,1],[2]]',
      run: `List<Object> out = new ArrayList<>();
LRUCache c = new LRUCache(2); out.add(null);
c.put(2, 1); out.add(null);
c.put(2, 2); out.add(null);
out.add(c.get(2));
c.put(1, 1); out.add(null);
c.put(4, 1); out.add(null);
out.add(c.get(2));
return out;`,
      expected: "H.listOf((Object) null, null, null, 2, null, null, -1)",
    },
    {
      input:
        '["LRUCache","put","put","put","put","get","get","get"]\n[[2],[1,1],[2,2],[1,10],[3,3],[1],[2],[3]]',
      run: `List<Object> out = new ArrayList<>();
LRUCache c = new LRUCache(2); out.add(null);
c.put(1, 1); out.add(null);
c.put(2, 2); out.add(null);
c.put(1, 10); out.add(null);
c.put(3, 3); out.add(null);
out.add(c.get(1));
out.add(c.get(2));
out.add(c.get(3));
return out;`,
      expected: "H.listOf((Object) null, null, null, null, null, 10, -1, 3)",
    },
    {
      input:
        '["LRUCache","put","put","get","put","get","get","get"]\n[[2],[1,1],[2,2],[1],[3,3],[2],[1],[3]]',
      run: `List<Object> out = new ArrayList<>();
LRUCache c = new LRUCache(2); out.add(null);
c.put(1, 1); out.add(null);
c.put(2, 2); out.add(null);
out.add(c.get(1));
c.put(3, 3); out.add(null);
out.add(c.get(2));
out.add(c.get(1));
out.add(c.get(3));
return out;`,
      expected: "H.listOf((Object) null, null, null, 1, null, -1, 1, 3)",
    },
    {
      input:
        '["LRUCache","put","put","put","get","put","get","get","put","get","get","get"]\n[[3],[1,1],[2,2],[3,3],[1],[4,4],[2],[3],[5,5],[1],[4],[5]]',
      run: `List<Object> out = new ArrayList<>();
LRUCache c = new LRUCache(3); out.add(null);
c.put(1, 1); out.add(null);
c.put(2, 2); out.add(null);
c.put(3, 3); out.add(null);
out.add(c.get(1));
c.put(4, 4); out.add(null);
out.add(c.get(2));
out.add(c.get(3));
c.put(5, 5); out.add(null);
out.add(c.get(1));
out.add(c.get(4));
out.add(c.get(5));
return out;`,
      expected: "H.listOf((Object) null, null, null, null, 1, null, -1, 3, null, -1, 4, 5)",
    },
    {
      input: '["LRUCache","put","get","put","get","get"]\n[[2],[0,0],[0],[1,0],[0],[1]]',
      run: `List<Object> out = new ArrayList<>();
LRUCache c = new LRUCache(2); out.add(null);
c.put(0, 0); out.add(null);
out.add(c.get(0));
c.put(1, 0); out.add(null);
out.add(c.get(0));
out.add(c.get(1));
return out;`,
      expected: "H.listOf((Object) null, null, 0, null, 0, 0)",
    },
    {
      input: "capacity = 1000, put(i, 2*i) for i = 0..9999, then get(i) for i = 0..9999; returns [hits, sum of hit values]",
      run: `LRUCache c = new LRUCache(1000);
for (int i = 0; i < 10000; i++) c.put(i, 2 * i);
long hits = 0, sum = 0;
for (int i = 0; i < 10000; i++) {
    int v = c.get(i);
    if (v != -1) { hits++; sum += v; }
}
return new long[]{hits, sum};`,
      expected: "new long[]{1000L, 18999000L}",
      hidden: true,
    },
  ],
  hints: [
    "You need O(1) lookup by key and O(1) way to know which key was used least recently. One structure can't do both alone.",
    "Pair a HashMap from key to node with a doubly linked list ordered by recency, most recent at the front.",
    "Sentinel head and tail nodes remove null checks. On every get or put, unlink the node and re-add it at the front; evict tail.prev when size exceeds capacity.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "So I'm designing a cache with a fixed capacity. Get returns the value or minus one, put inserts or updates, and when the cache is over capacity I evict the least recently used key. Both reads and writes count as a use, and both operations need to run in constant time. Is that right?",
      noteVi: "Xác nhận: get và put đều tính là 'used', cả hai phải O(1).",
    },
    {
      title: "Brute force",
      say: "A naive version keeps a list of keys in recency order and a map for values. Every access would search the list to move the key to the front, which is O of n per operation. That's correct, but it misses the constant time requirement.",
      noteVi: "List thường + tìm kiếm tuyến tính → O(n) mỗi thao tác.",
    },
    {
      title: "Key insight",
      say: "The bottleneck is finding and moving a key in the recency order. If the order is a doubly linked list and the hash map points straight at each node, I can unlink any node and move it to the front in constant time. The least recently used item is always the node right before the tail.",
      noteVi: "HashMap<key, Node> + doubly linked list: map trỏ thẳng tới node nên unlink O(1).",
    },
    {
      title: "Algorithm",
      say: "I use sentinel head and tail nodes so I never deal with null neighbors. On get, if the key exists I unlink its node, add it right after the head, and return its value. On put, if the key exists I update the value and move it to the front. Otherwise I create a node, add it to the front and to the map, and if the size goes over capacity I remove the node before the tail from both the list and the map.",
      code: `Node n = map.get(key);
if (n == null) return -1;
unlink(n);
addFront(n);
return n.val;`,
      noteVi: "Node lưu cả key để khi evict còn biết xóa key nào khỏi map.",
    },
    {
      title: "Dry run",
      say: "With capacity two, I put one and then two, so the order is two, one. Get one returns one and moves it to the front, so now it's one, two. Put three goes over capacity, so I evict the tail side, which is two. Then get two returns minus one, which matches the expected output.",
      noteVi: "Chạy tay ví dụ LeetCode để thấy get cũng làm thay đổi thứ tự.",
    },
    {
      title: "Complexity",
      say: "Every get and put does a hash lookup plus a few pointer updates, so each is O of one. Space is O of capacity for the map and the nodes.",
    },
    {
      title: "Edge cases",
      say: "Updating an existing key must not trigger an eviction and must refresh its recency. Capacity one means every new key evicts the previous one. And I store the key inside the node, because when I evict from the list I need that key to remove the entry from the map.",
      noteVi: "Lỗi hay gặp: quên move-to-front khi update, hoặc quên xóa khỏi map khi evict.",
    },
    {
      title: "Follow-ups",
      say: "In production Java I'd extend LinkedHashMap with access order set to true and override remove eldest entry. For thread safety I'd either guard it with a lock or use a library like Caffeine, which also gives a better hit rate than pure LRU. Other variations are adding time to live expiry, or an LFU cache, which is LeetCode four sixty.",
      noteVi: "LinkedHashMap(accessOrder=true) + removeEldestEntry; concurrent thì dùng Caffeine.",
    },
  ],
};

export default spec;

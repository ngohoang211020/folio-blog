import type { PlaygroundSpec } from "../types";

const spec: PlaygroundSpec = {
  slug: "lc-top-k-frequent",
  className: "Solution",
  starter: `class Solution {
    public int[] topKFrequent(int[] nums, int k) {
        // TODO: return the k most frequent elements (any order)
        return new int[0];
    }
}
`,
  solution: `class Solution {
    public int[] topKFrequent(int[] nums, int k) {
        Map<Integer, Integer> freq = new HashMap<>();
        for (int n : nums) freq.merge(n, 1, Integer::sum);

        // min-heap by count: the least frequent of the current top k sits on top
        PriorityQueue<Map.Entry<Integer, Integer>> heap =
            new PriorityQueue<>((a, b) -> Integer.compare(a.getValue(), b.getValue()));
        for (Map.Entry<Integer, Integer> e : freq.entrySet()) {
            heap.offer(e);
            if (heap.size() > k) heap.poll();
        }
        int[] res = new int[k];
        for (int i = k - 1; i >= 0; i--) res[i] = heap.poll().getKey();
        return res;
    }
}
`,
  cases: [
    {
      input: "nums = [1,1,1,2,2,3], k = 2",
      run: "return new Solution().topKFrequent(new int[]{1, 1, 1, 2, 2, 3}, 2);",
      expected: "new int[]{1, 2}",
      compare: "unordered",
    },
    {
      input: "nums = [1], k = 1",
      run: "return new Solution().topKFrequent(new int[]{1}, 1);",
      expected: "new int[]{1}",
      compare: "unordered",
    },
    {
      input: "nums = [4,1,-1,2,-1,2,3], k = 2",
      run: "return new Solution().topKFrequent(new int[]{4, 1, -1, 2, -1, 2, 3}, 2);",
      expected: "new int[]{-1, 2}",
      compare: "unordered",
    },
    {
      input: "nums = [5,5,5,5], k = 1",
      run: "return new Solution().topKFrequent(new int[]{5, 5, 5, 5}, 1);",
      expected: "new int[]{5}",
      compare: "unordered",
    },
    {
      input: "nums = [1,2,2,3,3,3], k = 3",
      run: "return new Solution().topKFrequent(new int[]{1, 2, 2, 3, 3, 3}, 3);",
      expected: "new int[]{1, 2, 3}",
      compare: "unordered",
    },
    {
      input: "nums = [0,0,-3,-3,-3,7], k = 1",
      run: "return new Solution().topKFrequent(new int[]{0, 0, -3, -3, -3, 7}, 1);",
      expected: "new int[]{-3}",
      compare: "unordered",
    },
    {
      input: "nums = [3,0,1,0], k = 1",
      run: "return new Solution().topKFrequent(new int[]{3, 0, 1, 0}, 1);",
      expected: "new int[]{0}",
      compare: "unordered",
    },
    {
      input: "nums = value v repeated v times for v = 1..140 (n = 9870), k = 10",
      run: `int[] a = new int[140 * 141 / 2];
int p = 0;
for (int v = 140; v >= 1; v--) for (int r = 0; r < v; r++) a[p++] = v;
return new Solution().topKFrequent(a, 10);`,
      expected: "new int[]{131, 132, 133, 134, 135, 136, 137, 138, 139, 140}",
      compare: "unordered",
      hidden: true,
    },
  ],
  hints: [
    "Start by counting how often each value appears.",
    "Once you have the counts, you need the k entries with the largest counts. Do you need to sort all of them?",
    "Keep a min-heap of size k ordered by count, popping when it grows past k. Or bucket the values by count (counts are at most n) and walk from the top bucket down.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "I return the k values that appear most often, in any order. The problem guarantees the answer is unique, so there's no tie at the k-th position to worry about. Values can be negative, and k is between one and the number of distinct values.",
      noteVi: "Trả về k giá trị xuất hiện nhiều nhất, thứ tự tùy ý, đáp án unique.",
    },
    {
      title: "Brute force",
      say: "The straightforward way is to count frequencies with a hash map, then sort all the distinct values by count and take the first k. That's O of n log n in the worst case, which is fine, but we can avoid sorting everything.",
      noteVi: "Baseline: đếm bằng HashMap rồi sort theo count, O(n log n).",
    },
    {
      title: "Key insight",
      say: "I only need the top k, not a full ranking. A min-heap of size k ordered by count keeps the k most frequent values seen so far, with the weakest one on top, ready to be kicked out. Another option is bucket sort, because a count can never exceed n.",
      noteVi: "Chỉ cần top k → min-heap size k theo count, hoặc bucket sort vì count ≤ n.",
    },
    {
      title: "Algorithm",
      say: "First I count with a hash map. Then for each map entry I push it into a min-heap ordered by count, and if the heap size goes above k, I pop the smallest. Finally I pop the k remaining entries into the result array.",
      code: `for (Map.Entry<Integer, Integer> e : freq.entrySet()) {
    heap.offer(e);
    if (heap.size() > k) heap.poll();
}`,
      noteVi: "Java 8: viết comparator bằng lambda theo getValue().",
    },
    {
      title: "Dry run",
      say: "Take one, one, one, two, two, three with k equal to two. The counts are one maps to three, two maps to two, three maps to one. Pushing all three entries makes the heap size three, so I pop the smallest count, which is the value three. What's left is one and two, and that's the answer.",
      noteVi: "Chạy tay [1,1,1,2,2,3], k = 2 → bỏ 3 (count 1), còn {1, 2}.",
    },
    {
      title: "Complexity",
      say: "Counting is O of n. Then each of the up to n distinct entries does a heap push and maybe a pop on a heap of size k, so overall it's O of n log k time, and O of n space for the map plus O of k for the heap.",
    },
    {
      title: "Edge cases",
      say: "A single element returns itself. If all elements are the same, there's one distinct value and k must be one. If k equals the number of distinct values, I return all of them. Negative numbers and zero are just keys in the map.",
      noteVi: "Edge: 1 phần tử, toàn giống nhau, k = số distinct, số âm.",
    },
    {
      title: "Follow-ups",
      say: "For a true O of n solution, I'd use bucket sort: an array of lists indexed by count, then walk from the highest bucket down until I've collected k values. For a huge stream, like trending hashtags, I'd use an approximate counter such as a Count-Min Sketch together with a heap per time window.",
      noteVi: "Follow-up: bucket sort O(n); stream lớn → Count-Min Sketch + heap.",
    },
  ],
};

export default spec;

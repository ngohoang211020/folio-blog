import type { PlaygroundSpec } from "../types";

const spec: PlaygroundSpec = {
  slug: "lc-sliding-window-maximum",
  className: "Solution",
  starter: `class Solution {
    public int[] maxSlidingWindow(int[] nums, int k) {
        // TODO: return the maximum of every window of size k, left to right
        return new int[0];
    }
}
`,
  solution: `class Solution {
    public int[] maxSlidingWindow(int[] nums, int k) {
        int n = nums.length;
        int[] result = new int[n - k + 1];
        Deque<Integer> dq = new ArrayDeque<>(); // indices, values strictly decreasing front to back
        for (int i = 0; i < n; i++) {
            if (!dq.isEmpty() && dq.peekFirst() <= i - k) dq.pollFirst();       // slid out of the window
            while (!dq.isEmpty() && nums[dq.peekLast()] <= nums[i]) dq.pollLast(); // can never be the max again
            dq.offerLast(i);
            if (i >= k - 1) result[i - k + 1] = nums[dq.peekFirst()];
        }
        return result;
    }
}
`,
  cases: [
    {
      input: "nums = [1,3,-1,-3,5,3,6,7], k = 3",
      run: "return new Solution().maxSlidingWindow(new int[]{1, 3, -1, -3, 5, 3, 6, 7}, 3);",
      expected: "new int[]{3, 3, 5, 5, 6, 7}",
    },
    {
      input: "nums = [1], k = 1",
      run: "return new Solution().maxSlidingWindow(new int[]{1}, 1);",
      expected: "new int[]{1}",
    },
    {
      input: "nums = [1,-1], k = 1",
      run: "return new Solution().maxSlidingWindow(new int[]{1, -1}, 1);",
      expected: "new int[]{1, -1}",
    },
    {
      input: "nums = [9,11], k = 2",
      run: "return new Solution().maxSlidingWindow(new int[]{9, 11}, 2);",
      expected: "new int[]{11}",
    },
    {
      input: "nums = [7,6,5,4,3,2,1], k = 3",
      run: "return new Solution().maxSlidingWindow(new int[]{7, 6, 5, 4, 3, 2, 1}, 3);",
      expected: "new int[]{7, 6, 5, 4, 3}",
    },
    {
      input: "nums = [2,2,2,2], k = 2",
      run: "return new Solution().maxSlidingWindow(new int[]{2, 2, 2, 2}, 2);",
      expected: "new int[]{2, 2, 2}",
    },
    {
      input: "nums = [1,3,1,2,0,5], k = 6",
      run: "return new Solution().maxSlidingWindow(new int[]{1, 3, 1, 2, 0, 5}, 6);",
      expected: "new int[]{5}",
    },
    {
      input: "nums = [-7,-8,7,5,7,1,6,0], k = 4",
      run: "return new Solution().maxSlidingWindow(new int[]{-7, -8, 7, 5, 7, 1, 6, 0}, 4);",
      expected: "new int[]{7, 7, 7, 7, 7}",
    },
    {
      input: "nums = [0,1,2,...,19999] (large, increasing), k = 100",
      run: `int[] a = new int[20000];
for (int i = 0; i < a.length; i++) a[i] = i;
return new Solution().maxSlidingWindow(a, 100);`,
      expected: "IntStream.range(0, 19901).map(j -> j + 99).toArray()",
      hidden: true,
    },
    {
      input: "nums = [i % 1000 for i in 0..9999] (sawtooth), k = 1000",
      run: `int[] a = new int[10000];
for (int i = 0; i < a.length; i++) a[i] = i % 1000;
return new Solution().maxSlidingWindow(a, 1000);`,
      expected: "IntStream.range(0, 9001).map(j -> 999).toArray()",
      hidden: true,
    },
  ],
  hints: [
    "Recomputing the max of each window costs O(k). Which elements in the window can never become the maximum again?",
    "If a newer element is greater than or equal to an older one, the older one is useless for every future window. Keep only candidates, in decreasing order.",
    "Use a deque of indices with decreasing values: pop from the back while smaller or equal than nums[i], pop from the front when the index leaves the window, and the front is the answer.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "I get an array and a window size k, and I return the maximum of every window of size k as it slides one step at a time, so there are n minus k plus one answers. I'll assume k is between one and n. Values can be negative and can repeat.",
      noteVi: "Kết quả có n - k + 1 phần tử; k hợp lệ từ 1 tới n.",
    },
    {
      title: "Brute force",
      say: "The simplest approach scans each window to find its maximum, which is O of n times k. With n up to a hundred thousand and a large k, that's too slow. A max heap with lazy deletion gets me to n log n, but I think I can do linear time.",
      noteVi: "Brute force O(n·k); heap O(n log n); mục tiêu O(n).",
    },
    {
      title: "Key insight",
      say: "If a new element is bigger than or equal to an older element in the window, that older one can never be the max again, because the new one stays in the window longer. So I only need to keep a list of candidates whose values are decreasing. That's a monotonic deque.",
      noteVi: "Phần tử cũ nhỏ hơn phần tử mới thì vô dụng mãi mãi → monotonic decreasing deque.",
    },
    {
      title: "Algorithm",
      say: "I store indices in a deque. For each index i, I first drop the front if it has slid out of the window. Then I pop from the back while the value there is less than or equal to nums of i, and push i on the back. Once i reaches k minus one, the front of the deque holds the max of the current window, so I record it.",
      code: `if (!dq.isEmpty() && dq.peekFirst() <= i - k) dq.pollFirst();
while (!dq.isEmpty() && nums[dq.peekLast()] <= nums[i]) dq.pollLast();
dq.offerLast(i);
if (i >= k - 1) result[i - k + 1] = nums[dq.peekFirst()];`,
      noteVi: "Lưu index (không lưu value) để biết khi nào phần tử rời window.",
    },
    {
      title: "Dry run",
      say: "Take one, three, minus one, minus three, five, three, six, seven with k equals three. Three pops one, then minus one is pushed, so the first window's max is three. Minus three is pushed, the front is still three, so three again. Then five arrives, pops everything smaller, and becomes the max. Continuing the same way gives three, three, five, five, six, seven.",
      noteVi: "Theo dõi deque qua từng bước để chứng minh front luôn là max.",
    },
    {
      title: "Complexity",
      say: "Each index is pushed once and popped at most once, so even with the inner while loop the total work is O of n. The deque holds at most k indices, so extra space is O of k, plus the output array.",
    },
    {
      title: "Edge cases",
      say: "When k is one, every element is its own answer. When k equals n, there's a single answer, the overall max. With duplicates, popping on less than or equal keeps the newest copy, which is fine and keeps the deque small. A strictly decreasing array is the case where the deque grows to size k, and the front removal handles it.",
      noteVi: "Mảng giảm dần là worst case cho kích thước deque; mảng tăng dần thì deque luôn chỉ 1 phần tử.",
    },
    {
      title: "Follow-ups",
      say: "The same monotonic idea solves sliding window minimum, daily temperatures, next greater element, and largest rectangle in a histogram. If the data were a stream, this deque works online with O of k memory. And if I needed the median instead of the max, I'd switch to two heaps.",
      noteVi: "Pattern monotonic stack/deque: 739, 496, 84; median → two heaps.",
    },
  ],
};

export default spec;

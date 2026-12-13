import type { PlaygroundSpec } from "../types";

const spec: PlaygroundSpec = {
  slug: "lc-kth-largest",
  className: "Solution",
  starter: `class Solution {
    public int findKthLargest(int[] nums, int k) {
        // TODO: return the k-th largest element (k-th in sorted order, not k-th distinct)
        return 0;
    }
}
`,
  solution: `class Solution {
    public int findKthLargest(int[] nums, int k) {
        PriorityQueue<Integer> heap = new PriorityQueue<>(); // min-heap of the k largest so far
        for (int n : nums) {
            heap.offer(n);
            if (heap.size() > k) heap.poll();
        }
        return heap.peek();
    }
}
`,
  cases: [
    {
      input: "nums = [3,2,1,5,6,4], k = 2",
      run: "return new Solution().findKthLargest(new int[]{3, 2, 1, 5, 6, 4}, 2);",
      expected: "5",
    },
    {
      input: "nums = [3,2,3,1,2,4,5,5,6], k = 4",
      run: "return new Solution().findKthLargest(new int[]{3, 2, 3, 1, 2, 4, 5, 5, 6}, 4);",
      expected: "4",
    },
    {
      input: "nums = [1], k = 1",
      run: "return new Solution().findKthLargest(new int[]{1}, 1);",
      expected: "1",
    },
    {
      input: "nums = [2,1], k = 1",
      run: "return new Solution().findKthLargest(new int[]{2, 1}, 1);",
      expected: "2",
    },
    {
      input: "nums = [-1,-1], k = 2",
      run: "return new Solution().findKthLargest(new int[]{-1, -1}, 2);",
      expected: "-1",
    },
    {
      input: "nums = [7,7,7,7], k = 3",
      run: "return new Solution().findKthLargest(new int[]{7, 7, 7, 7}, 3);",
      expected: "7",
    },
    {
      input: "nums = [-5,0,5,-10,10], k = 5",
      run: "return new Solution().findKthLargest(new int[]{-5, 0, 5, -10, 10}, 5);",
      expected: "-10",
    },
    {
      input: "nums = shuffled [-5000..4999] (n = 10000), k = 2500",
      run: `int[] a = new int[10000];
for (int i = 0; i < a.length; i++) a[i] = (int) ((i * 7919L) % 10000) - 5000;
return new Solution().findKthLargest(a, 2500);`,
      expected: "2500",
      hidden: true,
    },
    {
      input: "nums = [i % 10 for i in 0..9999] (many duplicates), k = 5000",
      run: `int[] a = new int[10000];
for (int i = 0; i < a.length; i++) a[i] = i % 10;
return new Solution().findKthLargest(a, 5000);`,
      expected: "5",
      hidden: true,
    },
  ],
  hints: [
    "Sorting gives O(n log n). Do you really need the whole array in order to know the k-th largest?",
    "Keep only the k largest values seen so far. Which data structure lets you drop the smallest of them quickly?",
    "Use a min-heap of size k: push each number, pop when the size exceeds k. The top is the answer. For average O(n), look at quickselect.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "I want the k-th largest in sorted order, so duplicates count separately. For example, in three, three, two, the second largest is three. I'll assume k is always valid, between one and the length of the array, and values can be negative.",
      noteVi: "K-th largest theo thứ tự sort, duplicate vẫn tính riêng, k luôn hợp lệ.",
    },
    {
      title: "Brute force",
      say: "The simplest approach is to sort the array and return the element at index n minus k. That's O of n log n time and it's perfectly fine as a baseline, but we can do better, since we don't need the full order.",
      noteVi: "Baseline: sort rồi lấy nums[n - k], O(n log n).",
    },
    {
      title: "Key insight",
      say: "I only care about the k largest numbers. If I keep them in a min-heap, the smallest of those k sits on top, and that's exactly the k-th largest. Any new number smaller than the top can never be in the answer set.",
      noteVi: "Min-heap size k: đỉnh heap chính là phần tử lớn thứ k.",
    },
    {
      title: "Algorithm",
      say: "I scan the array once. I push each number into a min-heap, and whenever the heap grows beyond k, I pop the smallest. After the scan, the heap holds the k largest values and I return its top.",
      code: `for (int n : nums) {
    heap.offer(n);
    if (heap.size() > k) heap.poll();
}
return heap.peek();`,
    },
    {
      title: "Dry run",
      say: "Take three, two, one, five, six, four with k equal to two. After three and two the heap is two and three. One comes in and is popped right away. Five pushes out two, six pushes out three, and four is popped immediately. The heap is five and six, so the top, five, is the answer.",
      noteVi: "Chạy tay [3,2,1,5,6,4], k = 2 → heap cuối {5,6}, trả về 5.",
    },
    {
      title: "Complexity",
      say: "Each of the n numbers does a push and maybe a pop on a heap of size k, so it's O of n log k time and O of k extra space. When k is small, that's close to linear.",
    },
    {
      title: "Edge cases",
      say: "A single element with k equal to one returns that element. All duplicates, like four sevens, still work because the heap keeps equal values. Negatives are fine since it's just comparisons, and k equal to n returns the minimum.",
      noteVi: "Edge: 1 phần tử, toàn duplicate, số âm, k = n → trả min.",
    },
    {
      title: "Follow-ups",
      say: "If they want linear time, I'd use quickselect: partition around a random pivot and only recurse into the side that contains index n minus k, which is O of n on average. The random pivot avoids the O of n squared worst case on sorted input. And for a stream, the size k heap is exactly the state I'd keep, like in Kth Largest Element in a Stream.",
      noteVi: "Follow-up: quickselect O(n) trung bình với random pivot; stream → giữ heap size k.",
    },
  ],
};

export default spec;

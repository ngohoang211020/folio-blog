import type { PlaygroundSpec } from "../types";

const spec: PlaygroundSpec = {
  slug: "lc-merge-k-sorted-lists",
  className: "Solution",
  starter: `// ListNode is predefined:
// class ListNode { int val; ListNode next; ListNode(int val) {...} ListNode(int val, ListNode next) {...} }
class Solution {
    public ListNode mergeKLists(ListNode[] lists) {
        // TODO: merge all sorted lists into one sorted list and return its head
        return null;
    }
}
`,
  solution: `class Solution {
    public ListNode mergeKLists(ListNode[] lists) {
        PriorityQueue<ListNode> heap = new PriorityQueue<>((a, b) -> Integer.compare(a.val, b.val));
        for (ListNode head : lists) if (head != null) heap.offer(head);

        ListNode dummy = new ListNode(0), tail = dummy;
        while (!heap.isEmpty()) {
            ListNode node = heap.poll();
            tail.next = node;
            tail = node;
            if (node.next != null) heap.offer(node.next);
        }
        return dummy.next;
    }
}
`,
  cases: [
    {
      input: "lists = [[1,4,5],[1,3,4],[2,6]]",
      run: "return new Solution().mergeKLists(H.lists(new int[]{1, 4, 5}, new int[]{1, 3, 4}, new int[]{2, 6}));",
      expected: "H.list(1, 1, 2, 3, 4, 4, 5, 6)",
    },
    {
      input: "lists = []",
      run: "return new Solution().mergeKLists(new ListNode[0]);",
      expected: "H.list()",
    },
    {
      input: "lists = [[]]",
      run: "return new Solution().mergeKLists(H.lists(new int[]{}));",
      expected: "H.list()",
    },
    {
      input: "lists = [[1]]",
      run: "return new Solution().mergeKLists(H.lists(new int[]{1}));",
      expected: "H.list(1)",
    },
    {
      input: "lists = [[],[2],[]]",
      run: "return new Solution().mergeKLists(H.lists(new int[]{}, new int[]{2}, new int[]{}));",
      expected: "H.list(2)",
    },
    {
      input: "lists = [[-3,-1,2],[-2,-2,5],[0]]",
      run: "return new Solution().mergeKLists(H.lists(new int[]{-3, -1, 2}, new int[]{-2, -2, 5}, new int[]{0}));",
      expected: "H.list(-3, -2, -2, -1, 0, 2, 5)",
    },
    {
      input: "lists = [[5,6,7],[1,2,3]]",
      run: "return new Solution().mergeKLists(H.lists(new int[]{5, 6, 7}, new int[]{1, 2, 3}));",
      expected: "H.list(1, 2, 3, 5, 6, 7)",
    },
    {
      input: "lists = [[1,1,1],[1,1],[1]]",
      run: "return new Solution().mergeKLists(H.lists(new int[]{1, 1, 1}, new int[]{1, 1}, new int[]{1}));",
      expected: "H.list(1, 1, 1, 1, 1, 1)",
    },
    {
      input: "k = 100 lists, list j = [j, j+100, j+200, ..., j+9900] (N = 10000)",
      run: `ListNode[] lists = new ListNode[100];
for (int j = 0; j < 100; j++) {
    int[] v = new int[100];
    for (int i = 0; i < 100; i++) v[i] = j + 100 * i;
    lists[j] = H.list(v);
}
return new Solution().mergeKLists(lists);`,
      expected: "H.list(IntStream.range(0, 10000).toArray())",
      hidden: true,
    },
  ],
  hints: [
    "At every step, the next node of the answer is the smallest among the current heads of the k lists.",
    "Scanning all k heads each time costs O(k) per node. Which structure gives you the minimum faster?",
    "Put the non-null heads in a min-heap by value. Pop the smallest, append it to a dummy-headed result, and push its next node if there is one.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "I get an array of k linked lists, each already sorted ascending, and I return one sorted list with all the nodes. The array can be empty, and individual lists can be empty too. I can reuse the existing nodes instead of creating new ones.",
      noteVi: "Hỏi rõ: mảng có thể rỗng, list con có thể null, được phép tái sử dụng node.",
    },
    {
      title: "Brute force",
      say: "One baseline is to dump every value into an array, sort it, and build a new list, which is O of N log N where N is the total number of nodes. Another is to merge the lists one by one into a running result, but that's O of k times N because the early nodes get copied over and over.",
      noteVi: "Baseline: gom hết rồi sort O(N log N), hoặc merge tuần tự O(kN).",
    },
    {
      title: "Key insight",
      say: "The next node in the answer is always the smallest of the k current heads. If I keep those heads in a min-heap, I can get the smallest in log k time instead of scanning all k lists.",
      noteVi: "Mấu chốt: node tiếp theo = min của k head → dùng min-heap.",
    },
    {
      title: "Algorithm",
      say: "I push every non-null head into a min-heap ordered by value. Then while the heap isn't empty, I pop the smallest node, attach it after the tail of my result, and if that node has a next, I push the next into the heap. A dummy head node keeps the appending code simple.",
      code: `while (!heap.isEmpty()) {
    ListNode node = heap.poll();
    tail.next = node;
    tail = node;
    if (node.next != null) heap.offer(node.next);
}`,
      noteVi: "Dùng dummy node để khỏi xử lý riêng trường hợp head.",
    },
    {
      title: "Dry run",
      say: "Take the lists one four five, one three four, and two six. The heap starts with one, one and two. I pop a one and push its next, four. I pop the other one and push three. Then I pop two and push six, pop three, then the two fours, then five and six. The result is one, one, two, three, four, four, five, six.",
      noteVi: "Chạy tay ví dụ LeetCode → [1,1,2,3,4,4,5,6].",
    },
    {
      title: "Complexity",
      say: "Every one of the N nodes is pushed and popped once, and the heap never holds more than k nodes, so the time is O of N log k. The extra space is O of k for the heap, since I reuse the nodes.",
    },
    {
      title: "Edge cases",
      say: "If the array is empty or every list is empty, the heap starts empty and I return null. I skip null heads when I fill the heap, so a list like empty, two, empty works. Duplicates and negative values are fine because it's just comparisons.",
      noteVi: "Edge: lists = [], lists = [[]], có list null ở giữa, duplicate, số âm.",
    },
    {
      title: "Follow-ups",
      say: "An alternative is divide and conquer: merge the lists in pairs, like merge sort, which is also O of N log k and needs no heap. This k-way merge is exactly what databases do in external sorting and in LSM tree compaction, and what a service does when it merges sorted results from several shards.",
      noteVi: "Follow-up: divide & conquer merge từng cặp; ứng dụng external sort, LSM compaction.",
    },
  ],
};

export default spec;

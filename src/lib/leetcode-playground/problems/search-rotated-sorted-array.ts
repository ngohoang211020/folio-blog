import type { PlaygroundSpec } from "../types";

const spec: PlaygroundSpec = {
  slug: "lc-search-rotated-sorted-array",
  className: "Solution",
  starter: `class Solution {
    public int search(int[] nums, int target) {
        // TODO: return the index of target in the rotated sorted array, or -1, in O(log n)
        return -1;
    }
}
`,
  solution: `class Solution {
    public int search(int[] nums, int target) {
        int lo = 0, hi = nums.length - 1;
        while (lo <= hi) {
            int mid = lo + (hi - lo) / 2;
            if (nums[mid] == target) return mid;
            if (nums[lo] <= nums[mid]) { // left half is sorted
                if (nums[lo] <= target && target < nums[mid]) hi = mid - 1;
                else lo = mid + 1;
            } else { // right half is sorted
                if (nums[mid] < target && target <= nums[hi]) lo = mid + 1;
                else hi = mid - 1;
            }
        }
        return -1;
    }
}
`,
  cases: [
    {
      input: "nums = [4,5,6,7,0,1,2], target = 0",
      run: "return new Solution().search(new int[]{4, 5, 6, 7, 0, 1, 2}, 0);",
      expected: "4",
    },
    {
      input: "nums = [4,5,6,7,0,1,2], target = 3",
      run: "return new Solution().search(new int[]{4, 5, 6, 7, 0, 1, 2}, 3);",
      expected: "-1",
    },
    {
      input: "nums = [1], target = 0",
      run: "return new Solution().search(new int[]{1}, 0);",
      expected: "-1",
    },
    {
      input: "nums = [1], target = 1",
      run: "return new Solution().search(new int[]{1}, 1);",
      expected: "0",
    },
    {
      input: "nums = [3,1], target = 1",
      run: "return new Solution().search(new int[]{3, 1}, 1);",
      expected: "1",
    },
    {
      input: "nums = [1,2,3,4,5,6], target = 5 (not rotated)",
      run: "return new Solution().search(new int[]{1, 2, 3, 4, 5, 6}, 5);",
      expected: "4",
    },
    {
      input: "nums = [6,7,8,1,2,3,4,5], target = 6",
      run: "return new Solution().search(new int[]{6, 7, 8, 1, 2, 3, 4, 5}, 6);",
      expected: "0",
    },
    {
      input: "nums = [-5,-2,0,3,-10,-8], target = -8",
      run: "return new Solution().search(new int[]{-5, -2, 0, 3, -10, -8}, -8);",
      expected: "5",
    },
    {
      input: "nums = [5,1,3], target = 5",
      run: "return new Solution().search(new int[]{5, 1, 3}, 5);",
      expected: "0",
    },
    {
      input: "nums = multiples of 3 below 30000, rotated by 3721 (large), targets = [0, 29997, 1, 11163]",
      run: `int n = 10000;
int[] a = new int[n];
for (int i = 0; i < n; i++) a[i] = ((i + 3721) % n) * 3;
Solution s = new Solution();
return new int[]{s.search(a, 0), s.search(a, 29997), s.search(a, 1), s.search(a, 11163)};`,
      expected: "new int[]{6279, 6278, -1, 0}",
      hidden: true,
    },
  ],
  hints: [
    "Binary search still works. When you split at mid, what can you say about at least one of the two halves?",
    "Compare nums[lo] with nums[mid]: if nums[lo] <= nums[mid], the left half is sorted; otherwise the right half is.",
    "Check if target lies inside the sorted half's range. If yes, search there; if not, search the other half.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "The array was sorted in increasing order with distinct values, then rotated at some unknown pivot. I return the index of the target, or minus one if it's missing, and I need O of log n time. It might not be rotated at all, and it could have just one element.",
      noteVi: "Giá trị phân biệt, có thể không bị rotate, cần O(log n).",
    },
    {
      title: "Brute force",
      say: "A linear scan finds the target in O of n, but that ignores the structure. Another option is to find the pivot with one binary search, then binary search the correct side, which works, but I can do it in a single pass.",
      noteVi: "Quét tuyến tính O(n); hoặc tìm pivot rồi binary search 2 lần.",
    },
    {
      title: "Key insight",
      say: "When I cut the array at mid, at least one half is still fully sorted. I can tell which one by comparing nums of lo with nums of mid. Once I know a half is sorted, checking whether the target is inside it is just a range check.",
      noteVi: "Mấu chốt: tại mid, luôn có ít nhất một nửa đã sorted.",
    },
    {
      title: "Algorithm",
      say: "Standard binary search with lo and hi. If nums of mid is the target, I return mid. If nums of lo is at most nums of mid, the left half is sorted, so if the target is between nums of lo and nums of mid I go left, otherwise right. Else the right half is sorted, and I do the mirror check with nums of mid and nums of hi.",
      code: `if (nums[lo] <= nums[mid]) {
    if (nums[lo] <= target && target < nums[mid]) hi = mid - 1;
    else lo = mid + 1;
} else {
    if (nums[mid] < target && target <= nums[hi]) lo = mid + 1;
    else hi = mid - 1;
}`,
    },
    {
      title: "Dry run",
      say: "Take four, five, six, seven, zero, one, two, and target zero. Mid is index three, value seven. Four is at most seven, so the left half is sorted, but zero isn't between four and seven, so I go right. Now lo is four and hi is six, mid is five, value one. Zero is at most one, so that left part is sorted, and zero is between zero and one, so hi becomes four. Mid is four, value zero, found at index four.",
      noteVi: "Ví dụ [4,5,6,7,0,1,2], target 0 → index 4.",
    },
    {
      title: "Complexity",
      say: "Each step throws away half of the range, so it's O of log n time, and I only use a few variables, so O of one space.",
    },
    {
      title: "Edge cases",
      say: "With two elements, lo and mid are the same index, which is why the check uses less than or equal, otherwise I'd pick the wrong half. An unrotated array just behaves like normal binary search. I compute mid as lo plus hi minus lo over two to avoid overflow.",
      noteVi: "Dùng <= khi so nums[lo] với nums[mid] (trường hợp lo == mid); mid = lo + (hi - lo) / 2.",
    },
    {
      title: "Follow-ups",
      say: "If duplicates are allowed, as in search in rotated sorted array two, I can't always tell which half is sorted, so when nums of lo equals nums of mid I just move lo up by one, and the worst case becomes O of n. A closely related question is finding the minimum in a rotated sorted array.",
      noteVi: "Follow-up: có duplicate (LC 81) → worst case O(n); Find Minimum in Rotated Sorted Array (153).",
    },
  ],
};

export default spec;

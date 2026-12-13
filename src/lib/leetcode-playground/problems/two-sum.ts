import type { PlaygroundSpec } from "../types";

const spec: PlaygroundSpec = {
  slug: "lc-two-sum",
  className: "Solution",
  starter: `class Solution {
    public int[] twoSum(int[] nums, int target) {
        // TODO: return the indices of the two numbers that add up to target
        return new int[0];
    }
}
`,
  solution: `class Solution {
    public int[] twoSum(int[] nums, int target) {
        Map<Integer, Integer> seen = new HashMap<>();
        for (int i = 0; i < nums.length; i++) {
            Integer j = seen.get(target - nums[i]);
            if (j != null) return new int[]{j, i};
            seen.put(nums[i], i);
        }
        throw new IllegalArgumentException("no solution");
    }
}
`,
  cases: [
    {
      input: "nums = [2,7,11,15], target = 9",
      run: "return new Solution().twoSum(new int[]{2, 7, 11, 15}, 9);",
      expected: "new int[]{0, 1}",
      compare: "unordered",
    },
    {
      input: "nums = [3,2,4], target = 6",
      run: "return new Solution().twoSum(new int[]{3, 2, 4}, 6);",
      expected: "new int[]{1, 2}",
      compare: "unordered",
    },
    {
      input: "nums = [3,3], target = 6",
      run: "return new Solution().twoSum(new int[]{3, 3}, 6);",
      expected: "new int[]{0, 1}",
      compare: "unordered",
    },
    {
      input: "nums = [-1,-2,-3,-4,-5], target = -8",
      run: "return new Solution().twoSum(new int[]{-1, -2, -3, -4, -5}, -8);",
      expected: "new int[]{2, 4}",
      compare: "unordered",
    },
    {
      input: "nums = [0,4,3,0], target = 0",
      run: "return new Solution().twoSum(new int[]{0, 4, 3, 0}, 0);",
      expected: "new int[]{0, 3}",
      compare: "unordered",
    },
    {
      input: "nums = [1..10000] (large), target = 19999",
      run: `int[] a = new int[10000];
for (int i = 0; i < a.length; i++) a[i] = i + 1;
return new Solution().twoSum(a, 19999);`,
      expected: "new int[]{9998, 9999}",
      compare: "unordered",
      hidden: true,
    },
  ],
  hints: [
    "For each number x, which other value do you need to have seen already?",
    "A HashMap from value to index lets you check for target - x in O(1).",
    "Check the map before inserting x, so you never pair an element with itself.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "Just to confirm: I return the two indices, not the values, there's exactly one valid answer, and I can't use the same element twice. Can the numbers be negative? Okay, I'll handle negatives and zeros too.",
      noteVi: "Hỏi lại đề: trả về index, đúng 1 đáp án, không dùng 1 phần tử 2 lần, có số âm.",
    },
    {
      title: "Brute force",
      say: "The simplest approach is to check every pair with two nested loops. That works, but it's O of n squared time, so for a large array it's too slow. Let me see if I can do it in one pass.",
      noteVi: "Brute force 2 vòng lặp O(n²) — nói ra để thể hiện baseline rồi tối ưu.",
    },
    {
      title: "Key insight",
      say: "For each number x, the partner I need is target minus x. So the question becomes: have I already seen that complement? A hash map from value to index answers that in constant time.",
      noteVi: "Mấu chốt: complement = target - x, tra HashMap O(1).",
    },
    {
      title: "Algorithm",
      say: "I walk the array once. For each index i, I look up target minus nums of i in the map. If it's there, I return that stored index and i. If not, I put nums of i with index i into the map and keep going. I check before inserting, so an element never pairs with itself.",
      code: `Integer j = seen.get(target - nums[i]);
if (j != null) return new int[]{j, i};
seen.put(nums[i], i);`,
    },
    {
      title: "Dry run",
      say: "Take nums two, seven, eleven, fifteen and target nine. At index zero I need seven, the map is empty, so I store two at zero. At index one I need two, and two is in the map at index zero, so I return zero and one.",
      noteVi: "Chạy tay ví dụ để interviewer thấy logic đúng.",
    },
    {
      title: "Complexity",
      say: "That's one pass, so O of n time, and the map holds up to n entries, so O of n extra space.",
    },
    {
      title: "Edge cases",
      say: "Duplicates like three and three work because I check before inserting. Negatives and zero are fine since it's just a lookup. If there were no answer, I'd throw or return an empty array, depending on what the caller expects.",
    },
    {
      title: "Follow-ups",
      say: "If the array were sorted, I'd use two pointers from both ends and get O of one extra space. If I needed all unique pairs, I'd sort and skip duplicates, like in three sum.",
      noteVi: "Follow-up hay gặp: mảng đã sort → two pointers; tìm tất cả cặp → 3Sum style.",
    },
  ],
};

export default spec;

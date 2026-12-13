import type { PlaygroundSpec } from "../types";

const spec: PlaygroundSpec = {
  slug: "lc-product-except-self",
  className: "Solution",
  starter: `class Solution {
    public int[] productExceptSelf(int[] nums) {
        // TODO: answer[i] = product of all nums except nums[i], O(n), no division
        return new int[nums.length];
    }
}
`,
  solution: `class Solution {
    public int[] productExceptSelf(int[] nums) {
        int n = nums.length;
        int[] ans = new int[n];
        ans[0] = 1;
        for (int i = 1; i < n; i++) ans[i] = ans[i - 1] * nums[i - 1]; // prefix
        int suffix = 1;
        for (int i = n - 1; i >= 0; i--) {
            ans[i] *= suffix; // times suffix
            suffix *= nums[i];
        }
        return ans;
    }
}
`,
  cases: [
    {
      input: "nums = [1,2,3,4]",
      run: "return new Solution().productExceptSelf(new int[]{1, 2, 3, 4});",
      expected: "new int[]{24, 12, 8, 6}",
    },
    {
      input: "nums = [-1,1,0,-3,3]",
      run: "return new Solution().productExceptSelf(new int[]{-1, 1, 0, -3, 3});",
      expected: "new int[]{0, 0, 9, 0, 0}",
    },
    {
      input: "nums = [2,3]",
      run: "return new Solution().productExceptSelf(new int[]{2, 3});",
      expected: "new int[]{3, 2}",
    },
    {
      input: "nums = [0,0]",
      run: "return new Solution().productExceptSelf(new int[]{0, 0});",
      expected: "new int[]{0, 0}",
    },
    {
      input: "nums = [0,4,5]",
      run: "return new Solution().productExceptSelf(new int[]{0, 4, 5});",
      expected: "new int[]{20, 0, 0}",
    },
    {
      input: "nums = [-2,-3,-4]",
      run: "return new Solution().productExceptSelf(new int[]{-2, -3, -4});",
      expected: "new int[]{12, 8, 6}",
    },
    {
      input: "nums = [1,1,1,1,1]",
      run: "return new Solution().productExceptSelf(new int[]{1, 1, 1, 1, 1});",
      expected: "new int[]{1, 1, 1, 1, 1}",
    },
    {
      input: "nums = [5,-1,2,0,3,0]",
      run: "return new Solution().productExceptSelf(new int[]{5, -1, 2, 0, 3, 0});",
      expected: "new int[]{0, 0, 0, 0, 0, 0}",
    },
    {
      input: "nums = 10000 alternating 1,-1 with nums[5000] = 2 (large) → [ans[0], ans[1], ans[5000], sum]",
      run: `int[] a = new int[10000];
for (int i = 0; i < a.length; i++) a[i] = i % 2 == 0 ? 1 : -1;
a[5000] = 2;
int[] r = new Solution().productExceptSelf(a);
long sum = 0;
for (int x : r) sum += x;
return new long[]{r[0], r[1], r[5000], sum};`,
      expected: "new long[]{2, -2, 1, -1}",
      hidden: true,
    },
    {
      input: "nums = 10000 ones with a single 0 at index 1234 (large) → [ans[1234], sum]",
      run: `int[] a = new int[10000];
Arrays.fill(a, 1);
a[1234] = 0;
int[] r = new Solution().productExceptSelf(a);
long sum = 0;
for (int x : r) sum += x;
return new long[]{r[1234], sum};`,
      expected: "new long[]{1, 1}",
      hidden: true,
    },
  ],
  hints: [
    "answer[i] splits into two parts: everything to the LEFT of i, and everything to the RIGHT of i.",
    "Build prefix products left to right into the output array, then fold in suffix products right to left.",
    "For O(1) extra space, keep the suffix product in a single variable during the second pass.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "For each index i, I return the product of every other element. I can't use division, and I need O of n time. The array has at least two elements and the products fit in a thirty two bit int. Zeros and negatives can appear.",
      noteVi: "Không dùng phép chia, O(n), có số 0 và số âm, kết quả vừa int.",
    },
    {
      title: "Brute force",
      say: "The brute force multiplies all other elements for each index, which is O of n squared. The classic shortcut is total product divided by nums of i, but division isn't allowed, and it breaks on zeros anyway.",
      noteVi: "Brute force O(n²); chia cho nums[i] bị cấm và lỗi khi có 0.",
    },
    {
      title: "Key insight",
      say: "The answer at i is the product of everything to its left times the product of everything to its right. Both of those are running products I can build in one sweep each, the prefix from the left and the suffix from the right.",
      noteVi: "answer[i] = prefix(trái) × suffix(phải).",
    },
    {
      title: "Algorithm",
      say: "First pass, left to right: answer of zero is one, and answer of i is answer of i minus one times nums of i minus one. Second pass, right to left: I keep a running suffix starting at one, multiply it into answer of i, then multiply nums of i into the suffix.",
      code: `for (int i = 1; i < n; i++) ans[i] = ans[i - 1] * nums[i - 1];
int suffix = 1;
for (int i = n - 1; i >= 0; i--) {
    ans[i] *= suffix;
    suffix *= nums[i];
}`,
    },
    {
      title: "Dry run",
      say: "Take one, two, three, four. The prefix pass gives one, one, two, six. Now right to left with suffix one: index three stays six, suffix becomes four. Index two is two times four, eight, suffix twelve. Index one is one times twelve, twelve, suffix twenty four. Index zero is one times twenty four. The answer is twenty four, twelve, eight, six.",
      noteVi: "Prefix: [1,1,2,6]; nhân suffix từ phải: [24,12,8,6].",
    },
    {
      title: "Complexity",
      say: "Two linear passes, so O of n time. Besides the output array, I only use one variable for the suffix, so O of one extra space.",
    },
    {
      title: "Edge cases",
      say: "With one zero, only the zero's position gets a nonzero value, the product of the rest. With two or more zeros, everything is zero. Negatives just flow through the multiplication. All of this falls out naturally because I never divide.",
      noteVi: "Một số 0 → chỉ vị trí đó khác 0; hai số 0 trở lên → toàn 0.",
    },
    {
      title: "Follow-ups",
      say: "The same prefix and suffix idea shows up in trapping rain water, with prefix max and suffix max, and in range sum queries with prefix sums. If overflow were a concern, I'd switch to long or ask whether the answer should be taken modulo some number.",
      noteVi: "Cùng pattern prefix/suffix: Trapping Rain Water, Range Sum Query.",
    },
  ],
};

export default spec;

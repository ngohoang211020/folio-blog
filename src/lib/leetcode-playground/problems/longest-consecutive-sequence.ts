import type { PlaygroundSpec } from "../types";

const spec: PlaygroundSpec = {
  slug: "lc-longest-consecutive-sequence",
  className: "Solution",
  starter: `class Solution {
    public int longestConsecutive(int[] nums) {
        // TODO: return the length of the longest run of consecutive integers, in O(n)
        return 0;
    }
}
`,
  solution: `class Solution {
    public int longestConsecutive(int[] nums) {
        Set<Integer> set = new HashSet<>();
        for (int n : nums) set.add(n);
        int best = 0;
        for (int n : set) {
            if (set.contains(n - 1)) continue; // not the start of a run
            int len = 1;
            while (set.contains(n + len)) len++;
            best = Math.max(best, len);
        }
        return best;
    }
}
`,
  cases: [
    {
      input: "nums = [100,4,200,1,3,2]",
      run: "return new Solution().longestConsecutive(new int[]{100, 4, 200, 1, 3, 2});",
      expected: "4",
    },
    {
      input: "nums = [0,3,7,2,5,8,4,6,0,1]",
      run: "return new Solution().longestConsecutive(new int[]{0, 3, 7, 2, 5, 8, 4, 6, 0, 1});",
      expected: "9",
    },
    {
      input: "nums = [1,0,1,2]",
      run: "return new Solution().longestConsecutive(new int[]{1, 0, 1, 2});",
      expected: "3",
    },
    {
      input: "nums = []",
      run: "return new Solution().longestConsecutive(new int[]{});",
      expected: "0",
    },
    {
      input: "nums = [7]",
      run: "return new Solution().longestConsecutive(new int[]{7});",
      expected: "1",
    },
    {
      input: "nums = [5,5,5,5]",
      run: "return new Solution().longestConsecutive(new int[]{5, 5, 5, 5});",
      expected: "1",
    },
    {
      input: "nums = [-3,-1,-2,10,0,11]",
      run: "return new Solution().longestConsecutive(new int[]{-3, -1, -2, 10, 0, 11});",
      expected: "4",
    },
    {
      input: "nums = [1000000000,-1000000000,999999999]",
      run: "return new Solution().longestConsecutive(new int[]{1000000000, -1000000000, 999999999});",
      expected: "2",
    },
    {
      input: "nums = permutation of 0..9999 (large)",
      run: `int[] a = new int[10000];
for (int i = 0; i < a.length; i++) a[i] = (int) ((i * 7919L) % 10000);
return new Solution().longestConsecutive(a);`,
      expected: "10000",
      hidden: true,
    },
    {
      input: "nums = 9950 even numbers + run 1000000..1000049 (large)",
      run: `int[] a = new int[10000];
for (int i = 0; i < 9950; i++) a[i] = i * 2;
for (int i = 0; i < 50; i++) a[9950 + i] = 1000049 - i;
return new Solution().longestConsecutive(a);`,
      expected: "50",
      hidden: true,
    },
  ],
  hints: [
    "Sorting works in n log n, but the problem wants linear time. What structure gives O(1) membership checks?",
    "Put everything in a HashSet. Only start counting from a number x when x - 1 is NOT in the set.",
    "From each start, walk x + 1, x + 2, ... while they exist. Iterate over the set, not the array, to skip duplicates.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "So I get an unsorted array of integers and I return the length of the longest run of consecutive values, where the values don't need to be adjacent in the array. Duplicates don't extend a run, and an empty array gives zero. The problem asks for linear time, so sorting is out as the final answer.",
      noteVi: "Hỏi lại: không cần liền kề trong mảng, duplicate không tính, mảng rỗng trả 0, yêu cầu O(n).",
    },
    {
      title: "Brute force",
      say: "The easy approach is to sort the array and scan it, counting runs and skipping duplicates. That's O of n log n time. A naive set approach that counts upward from every number is even worse, it can be O of n squared on one long run.",
      noteVi: "Sort rồi quét: O(n log n). Đếm từ mọi phần tử: có thể O(n²).",
    },
    {
      title: "Key insight",
      say: "I put all numbers in a hash set. A number x is the start of a run only if x minus one is not in the set. If I only count upward from starts, every number gets visited at most twice in total, which keeps the whole thing linear.",
      noteVi: "Mấu chốt: chỉ đếm từ điểm bắt đầu chuỗi (x - 1 không có trong set).",
    },
    {
      title: "Algorithm",
      say: "First I add every number to a hash set. Then I loop over the set. If n minus one is in the set, I skip n. Otherwise I count how far n plus len stays in the set, and I update the best length.",
      code: `for (int n : set) {
    if (set.contains(n - 1)) continue;
    int len = 1;
    while (set.contains(n + len)) len++;
    best = Math.max(best, len);
}`,
    },
    {
      title: "Dry run",
      say: "Take one hundred, four, two hundred, one, three, two. One hundred is a start, its run is just one. Four is skipped because three exists. Two hundred is a start of length one. One is a start because zero is missing, and I count one, two, three, four, so length four. Two and three are skipped. The answer is four.",
      noteVi: "Chỉ 100, 200, 1 là điểm bắt đầu; chuỗi từ 1 dài 4.",
    },
    {
      title: "Complexity",
      say: "Building the set is O of n. In the main loop, each number is touched once as a candidate and at most once while extending a run, so the total is O of n time. The set takes O of n extra space.",
    },
    {
      title: "Edge cases",
      say: "An empty array returns zero, and a single element returns one. Duplicates collapse in the set, so five, five, five gives one. Negative numbers work the same way. Values up to plus or minus one billion fit in an int, so n plus one never overflows.",
      noteVi: "Rỗng → 0, duplicate gộp trong set, số âm OK.",
    },
    {
      title: "Follow-ups",
      say: "An alternative is union find, joining each number with its neighbor plus one and tracking component sizes. If numbers arrive as a stream, I could keep a map from each run's endpoints to its length and merge runs as new numbers arrive, which gives the answer after every insert.",
      noteVi: "Follow-up: Union-Find; dữ liệu streaming → map lưu độ dài tại hai đầu mút.",
    },
  ],
};

export default spec;

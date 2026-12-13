import type { PlaygroundSpec } from "../types";

const spec: PlaygroundSpec = {
  slug: "lc-merge-intervals",
  className: "Solution",
  starter: `class Solution {
    public int[][] merge(int[][] intervals) {
        // TODO: merge all overlapping intervals, return them sorted by start
        return new int[0][];
    }
}
`,
  solution: `class Solution {
    public int[][] merge(int[][] intervals) {
        Arrays.sort(intervals, (a, b) -> Integer.compare(a[0], b[0]));
        List<int[]> out = new ArrayList<>();
        for (int[] cur : intervals) {
            if (out.isEmpty() || out.get(out.size() - 1)[1] < cur[0]) {
                out.add(new int[]{cur[0], cur[1]});
            } else {
                int[] last = out.get(out.size() - 1);
                last[1] = Math.max(last[1], cur[1]);
            }
        }
        return out.toArray(new int[0][]);
    }
}
`,
  cases: [
    {
      input: "intervals = [[1,3],[2,6],[8,10],[15,18]]",
      run: "return new Solution().merge(new int[][]{{1, 3}, {2, 6}, {8, 10}, {15, 18}});",
      expected: "new int[][]{{1, 6}, {8, 10}, {15, 18}}",
      compare: "unordered",
    },
    {
      input: "intervals = [[1,4],[4,5]]",
      run: "return new Solution().merge(new int[][]{{1, 4}, {4, 5}});",
      expected: "new int[][]{{1, 5}}",
      compare: "unordered",
    },
    {
      input: "intervals = [[4,7],[1,4]]",
      run: "return new Solution().merge(new int[][]{{4, 7}, {1, 4}});",
      expected: "new int[][]{{1, 7}}",
      compare: "unordered",
    },
    {
      input: "intervals = [[1,1]]",
      run: "return new Solution().merge(new int[][]{{1, 1}});",
      expected: "new int[][]{{1, 1}}",
      compare: "unordered",
    },
    {
      input: "intervals = [[1,10],[2,3],[4,5]]",
      run: "return new Solution().merge(new int[][]{{1, 10}, {2, 3}, {4, 5}});",
      expected: "new int[][]{{1, 10}}",
      compare: "unordered",
    },
    {
      input: "intervals = [[5,6],[1,2],[3,4]]",
      run: "return new Solution().merge(new int[][]{{5, 6}, {1, 2}, {3, 4}});",
      expected: "new int[][]{{1, 2}, {3, 4}, {5, 6}}",
      compare: "unordered",
    },
    {
      input: "intervals = [[2,3],[2,2],[3,3],[1,3],[5,7],[2,2],[4,6]]",
      run: "return new Solution().merge(new int[][]{{2, 3}, {2, 2}, {3, 3}, {1, 3}, {5, 7}, {2, 2}, {4, 6}});",
      expected: "new int[][]{{1, 3}, {4, 7}}",
      compare: "unordered",
    },
    {
      input: "intervals = [[0,0],[0,0]]",
      run: "return new Solution().merge(new int[][]{{0, 0}, {0, 0}});",
      expected: "new int[][]{{0, 0}}",
      compare: "unordered",
    },
    {
      input: "intervals = [[i,i+1] for i = 9999 down to 0] (large, touching chain)",
      run: `int[][] a = new int[10000][];
for (int i = 0; i < 10000; i++) a[i] = new int[]{9999 - i, 10000 - i};
return new Solution().merge(a);`,
      expected: "new int[][]{{0, 10000}}",
      compare: "unordered",
      hidden: true,
    },
    {
      input: "intervals = [[2i,2i+1] for i = 9999 down to 0] (large, disjoint) → count",
      run: `int[][] a = new int[10000][];
for (int i = 0; i < 10000; i++) a[i] = new int[]{2 * (9999 - i), 2 * (9999 - i) + 1};
int[][] r = new Solution().merge(a);
return r.length + " " + Arrays.toString(r[0]) + " " + Arrays.toString(r[r.length - 1]);`,
      expected: '"10000 [0, 1] [19998, 19999]"',
      hidden: true,
    },
  ],
  hints: [
    "Overlaps are hard to spot in random order. What ordering makes overlapping intervals sit next to each other?",
    "Sort by start. Then each interval either overlaps the last merged one or starts a new group.",
    "It overlaps when cur.start <= last.end (touching counts). Extend with last.end = max(last.end, cur.end) to handle containment.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "I get a list of intervals, each with a start and an end, and I merge any that overlap. Do intervals that just touch, like one to four and four to five, count as overlapping? Okay, they do, so they merge. The input isn't necessarily sorted, and I can return the result in any order, though sorted is natural.",
      noteVi: "Hỏi: chạm nhau (end == start) có merge không? Có. Input chưa sort.",
    },
    {
      title: "Brute force",
      say: "A brute force would compare every pair and keep merging until nothing changes. That's at least O of n squared and messy to get right. The real difficulty is that overlapping intervals can be anywhere in the input.",
      noteVi: "So sánh mọi cặp: O(n²), rối.",
    },
    {
      title: "Key insight",
      say: "If I sort by start time, any interval that overlaps the current merged group must come right after it. So one linear scan after sorting is enough. I only ever need to compare with the last merged interval.",
      noteVi: "Sort theo start → các interval chồng nhau nằm liền kề, chỉ cần so với interval cuối cùng đã merge.",
    },
    {
      title: "Algorithm",
      say: "I sort by start. For each interval, if the output is empty or the last merged end is less than the current start, there's a gap, so I add a new interval. Otherwise they overlap, and I set the last end to the max of the two ends.",
      code: `if (out.isEmpty() || out.get(out.size() - 1)[1] < cur[0]) {
    out.add(new int[]{cur[0], cur[1]});
} else {
    int[] last = out.get(out.size() - 1);
    last[1] = Math.max(last[1], cur[1]);
}`,
    },
    {
      title: "Dry run",
      say: "Take one to three, two to six, eight to ten, fifteen to eighteen. After sorting nothing moves. I add one to three. Two starts before three, so I extend to one to six. Eight is past six, so I add eight to ten. Fifteen is past ten, so I add fifteen to eighteen. The result is three intervals.",
      noteVi: "[1,3]+[2,6] → [1,6]; [8,10], [15,18] tách riêng.",
    },
    {
      title: "Complexity",
      say: "Sorting dominates at O of n log n time. The scan is O of n. The output can hold up to n intervals, so O of n space, plus whatever the sort uses internally.",
    },
    {
      title: "Edge cases",
      say: "Touching intervals merge because I use strictly less than for the gap check. An interval fully inside another, like two to three inside one to ten, is handled by taking the max end instead of just the current end. A single interval comes back unchanged, and duplicates simply merge.",
      noteVi: "Dùng max cho end để xử lý interval nằm gọn bên trong; dùng < để interval chạm nhau vẫn merge.",
    },
    {
      title: "Follow-ups",
      say: "Insert interval is the same idea when the list is already sorted, and it runs in linear time. Meeting rooms two asks how many rooms you need, which I'd solve by sorting by start and keeping a min heap of end times. For a stream of intervals, I'd keep them in a tree map keyed by start.",
      noteVi: "Follow-up: Insert Interval (57), Meeting Rooms II (253 — min-heap end time), TreeMap cho streaming.",
    },
  ],
};

export default spec;

import type { PlaygroundSpec } from "../types";

const spec: PlaygroundSpec = {
  slug: "lc-binary-tree-level-order",
  className: "Solution",
  starter: `// TreeNode is predefined:
// class TreeNode { int val; TreeNode left; TreeNode right; }
class Solution {
    public List<List<Integer>> levelOrder(TreeNode root) {
        // TODO: return the node values level by level, left to right
        return new ArrayList<>();
    }
}
`,
  solution: `class Solution {
    public List<List<Integer>> levelOrder(TreeNode root) {
        List<List<Integer>> result = new ArrayList<>();
        if (root == null) return result;
        ArrayDeque<TreeNode> queue = new ArrayDeque<>();
        queue.add(root);
        while (!queue.isEmpty()) {
            int size = queue.size(); // nodes in the current level
            List<Integer> level = new ArrayList<>(size);
            for (int i = 0; i < size; i++) {
                TreeNode node = queue.poll();
                level.add(node.val);
                if (node.left != null) queue.add(node.left);
                if (node.right != null) queue.add(node.right);
            }
            result.add(level);
        }
        return result;
    }
}
`,
  cases: [
    {
      input: "root = [3,9,20,null,null,15,7]",
      run: "return new Solution().levelOrder(H.tree(3, 9, 20, null, null, 15, 7));",
      expected: "Arrays.asList(Arrays.asList(3), Arrays.asList(9, 20), Arrays.asList(15, 7))",
    },
    {
      input: "root = [1]",
      run: "return new Solution().levelOrder(H.tree(1));",
      expected: "Arrays.asList(Arrays.asList(1))",
    },
    {
      input: "root = []",
      run: "return new Solution().levelOrder(null);",
      expected: "new ArrayList<List<Integer>>()",
    },
    {
      input: "root = [1,2,3,4,5,6,7]",
      run: "return new Solution().levelOrder(H.tree(1, 2, 3, 4, 5, 6, 7));",
      expected: "Arrays.asList(Arrays.asList(1), Arrays.asList(2, 3), Arrays.asList(4, 5, 6, 7))",
    },
    {
      input: "root = [1,2,null,3,null,4] (left-leaning chain)",
      run: "return new Solution().levelOrder(H.tree(1, 2, null, 3, null, 4));",
      expected: "Arrays.asList(Arrays.asList(1), Arrays.asList(2), Arrays.asList(3), Arrays.asList(4))",
    },
    {
      input: "root = [1,null,2,null,3] (right-leaning chain)",
      run: "return new Solution().levelOrder(H.tree(1, null, 2, null, 3));",
      expected: "Arrays.asList(Arrays.asList(1), Arrays.asList(2), Arrays.asList(3))",
    },
    {
      input: "root = [-1,-2,0,null,5,null,-3]",
      run: "return new Solution().levelOrder(H.tree(-1, -2, 0, null, 5, null, -3));",
      expected: "Arrays.asList(Arrays.asList(-1), Arrays.asList(-2, 0), Arrays.asList(5, -3))",
    },
    {
      input: "root = [1,2,3,...,10000] (complete tree); result summarized as first..last per level",
      run: `Integer[] v = new Integer[10000];
for (int i = 0; i < v.length; i++) v[i] = i + 1;
List<List<Integer>> levels = new Solution().levelOrder(H.tree(v));
List<String> summary = new ArrayList<>();
for (List<Integer> level : levels) summary.add(level.get(0) + ".." + level.get(level.size() - 1) + "#" + level.size());
return summary;`,
      expected: `Arrays.asList("1..1#1", "2..3#2", "4..7#4", "8..15#8", "16..31#16", "32..63#32", "64..127#64",
    "128..255#128", "256..511#256", "512..1023#512", "1024..2047#1024", "2048..4095#2048",
    "4096..8191#4096", "8192..10000#1809")`,
      hidden: true,
    },
  ],
  hints: [
    "Process the tree one level at a time. Which data structure gives you nodes in the order you discovered them?",
    "Use a queue for BFS. The trick is knowing where one level ends and the next begins.",
    "At the start of each round, snapshot queue.size(): poll exactly that many nodes into one list, pushing their children for the next round.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "So I return a list of lists, one inner list per depth, with values from left to right. If the tree is empty, I return an empty list. Values can be any integers, including negatives, and that doesn't change anything.",
      noteVi: "Xác nhận output: list of lists theo từng level, cây rỗng trả về list rỗng.",
    },
    {
      title: "Brute force",
      say: "One simple option is a depth first search that passes the depth down, and appends each value to the list at that depth. That actually works in O of n too. But the problem is naturally about levels, so breadth first search is the more direct fit, and it's the template interviewers expect.",
      noteVi: "DFS kèm depth cũng được, nhưng BFS là cách tự nhiên và hay được kỳ vọng.",
    },
    {
      title: "Key insight",
      say: "A queue gives me nodes in the order I discovered them, which is level by level. The only tricky part is knowing where a level ends. If I record the queue size before I start processing, that number is exactly how many nodes belong to the current level.",
      noteVi: "Mấu chốt: chụp queue.size() trước mỗi vòng = số node của level hiện tại.",
    },
    {
      title: "Algorithm",
      say: "I push the root. While the queue isn't empty, I read its size, then poll exactly that many nodes. For each one I add its value to the current level list and push its non null children. When the inner loop ends, I add the level list to the result.",
      code: `int size = queue.size();
List<Integer> level = new ArrayList<>(size);
for (int i = 0; i < size; i++) {
    TreeNode node = queue.poll();
    level.add(node.val);
    if (node.left != null) queue.add(node.left);
    if (node.right != null) queue.add(node.right);
}
result.add(level);`,
    },
    {
      title: "Dry run",
      say: "Take the tree three, with children nine and twenty, where twenty has children fifteen and seven. First round, the size is one, I poll three and push nine and twenty. Second round, the size is two, I poll nine and twenty, and push fifteen and seven. Third round gives fifteen and seven, so the answer is three, then nine and twenty, then fifteen and seven.",
      noteVi: "Chạy tay: [3] → [9,20] → [15,7].",
    },
    {
      title: "Complexity",
      say: "Every node is pushed and polled exactly once, so it's O of n time. The queue holds at most one level at a time, so extra space is O of the tree's width, which is about n over two for a full tree.",
      noteVi: "Time O(n), space O(width) — tối đa khoảng n/2 với cây đầy đủ.",
    },
    {
      title: "Edge cases",
      say: "An empty tree returns an empty list right away. A single node gives one level. A skewed tree that's basically a linked list gives n levels with one value each, and BFS has no recursion, so there's no risk of a stack overflow.",
    },
    {
      title: "Follow-ups",
      say: "The same template solves a lot of variants. For right side view, I keep the last value of each level. For zigzag order, I reverse every other level or add to the front. For minimum depth, I return as soon as I hit the first leaf.",
      noteVi: "Cùng template: Right Side View (199), Zigzag (103), Min Depth (111), Average of Levels (637).",
    },
  ],
};

export default spec;

import type { PlaygroundSpec } from "../types";

/** Builds a complete BST holding 1..n (level-order array) via an iterative in-order walk over heap indices. */
const BUILD_BST = `int n = 10000;
Integer[] v = new Integer[n];
int next = 1;
ArrayDeque<Integer> stack = new ArrayDeque<>();
int cur = 0;
while (cur < n || !stack.isEmpty()) {
    while (cur < n) { stack.push(cur); cur = 2 * cur + 1; }
    cur = stack.pop();
    v[cur] = next++;
    cur = 2 * cur + 2;
}`;

const spec: PlaygroundSpec = {
  slug: "lc-validate-bst",
  className: "Solution",
  starter: `// TreeNode is predefined:
// class TreeNode { int val; TreeNode left; TreeNode right; }
class Solution {
    public boolean isValidBST(TreeNode root) {
        // TODO: return true if the tree is a valid binary search tree
        return false;
    }
}
`,
  solution: `class Solution {
    public boolean isValidBST(TreeNode root) {
        return valid(root, Long.MIN_VALUE, Long.MAX_VALUE);
    }

    // every node must lie strictly between low and high
    private boolean valid(TreeNode node, long low, long high) {
        if (node == null) return true;
        if (node.val <= low || node.val >= high) return false;
        return valid(node.left, low, node.val) && valid(node.right, node.val, high);
    }
}
`,
  cases: [
    {
      input: "root = [2,1,3]",
      run: "return new Solution().isValidBST(H.tree(2, 1, 3));",
      expected: "true",
    },
    {
      input: "root = [5,1,4,null,null,3,6]",
      run: "return new Solution().isValidBST(H.tree(5, 1, 4, null, null, 3, 6));",
      expected: "false",
    },
    {
      input: "root = [5,4,6,null,null,3,7] (3 is deep in the right subtree of 5)",
      run: "return new Solution().isValidBST(H.tree(5, 4, 6, null, null, 3, 7));",
      expected: "false",
    },
    {
      input: "root = [2,2,2] (duplicates)",
      run: "return new Solution().isValidBST(H.tree(2, 2, 2));",
      expected: "false",
    },
    {
      input: "root = [1]",
      run: "return new Solution().isValidBST(H.tree(1));",
      expected: "true",
    },
    {
      input: "root = [2147483647]",
      run: "return new Solution().isValidBST(H.tree(Integer.MAX_VALUE));",
      expected: "true",
    },
    {
      input: "root = [-2147483648,null,2147483647]",
      run: "return new Solution().isValidBST(H.tree(Integer.MIN_VALUE, null, Integer.MAX_VALUE));",
      expected: "true",
    },
    {
      input: "root = [8,4,12,2,6,10,14,1,3,5,7,9,11,13,15]",
      run: "return new Solution().isValidBST(H.tree(8, 4, 12, 2, 6, 10, 14, 1, 3, 5, 7, 9, 11, 13, 15));",
      expected: "true",
    },
    {
      input: "complete BST holding 1..10000 (large)",
      run: `${BUILD_BST}
return new Solution().isValidBST(H.tree(v));`,
      expected: "true",
      hidden: true,
    },
    {
      input: "complete BST holding 1..10000 with the last leaf replaced by 0",
      run: `${BUILD_BST}
v[n - 1] = 0;
return new Solution().isValidBST(H.tree(v));`,
      expected: "false",
      hidden: true,
    },
  ],
  hints: [
    "Checking each node only against its direct children is not enough. Why?",
    "Every node must fit inside a range defined by its ancestors. Pass that range down the recursion.",
    "Going left, the upper bound becomes node.val; going right, the lower bound becomes node.val. Use long bounds so Integer.MIN_VALUE and MAX_VALUE still work.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "A valid binary search tree means everything in the left subtree is strictly smaller than the node, and everything in the right subtree is strictly bigger, recursively. So duplicates make it invalid. Can node values reach the integer minimum or maximum? Okay, I'll make sure those work.",
      noteVi: "Xác nhận: strict (không cho trùng), giá trị có thể là Integer.MIN/MAX.",
    },
    {
      title: "Brute force",
      say: "The tempting approach is to compare each node with just its left and right child. That's actually wrong. In the tree five, four, six, where six has a left child three, every parent child pair looks fine, but three sits in the right subtree of five, so it's invalid. A correct brute force would check each node against the max of its whole left subtree and the min of its right subtree, which is O of n squared.",
      noteVi: "Bẫy phổ biến: chỉ so với con trực tiếp là sai — node sâu phải thỏa mọi tổ tiên.",
    },
    {
      title: "Key insight",
      say: "Instead of looking down, I can pass constraints down. Each node must lie strictly inside a range, a low and a high bound, that comes from its ancestors. When I go left, the current value becomes the new upper bound. When I go right, it becomes the new lower bound.",
      noteVi: "Mấu chốt: truyền khoảng (low, high) xuống; đi trái thì high = val, đi phải thì low = val.",
    },
    {
      title: "Algorithm",
      say: "I write a helper that takes a node, a low, and a high. A null node is valid. If the value is less than or equal to low, or greater than or equal to high, I return false. Otherwise I recurse left with the range low to the value, and right with the value to high. I start with long min and long max so integer extremes don't break the comparison.",
      code: `private boolean valid(TreeNode node, long low, long high) {
    if (node == null) return true;
    if (node.val <= low || node.val >= high) return false;
    return valid(node.left, low, node.val) && valid(node.right, node.val, high);
}`,
    },
    {
      title: "Dry run",
      say: "Take five, four, six, with three as the left child of six. Five is inside minus infinity to infinity. Four is inside minus infinity to five, so that's fine. Six is inside five to infinity, fine. Then three must be inside five to six, and it isn't, so I return false.",
      noteVi: "Chạy tay: node 3 phải nằm trong (5, 6) → sai → false.",
    },
    {
      title: "Complexity",
      say: "I visit each node once with constant work, so it's O of n time. The recursion stack is O of h, the height of the tree, which is log n for a balanced tree and n in the worst case.",
      noteVi: "Time O(n), space O(h) cho stack đệ quy.",
    },
    {
      title: "Edge cases",
      say: "An empty tree or a single node is valid. Duplicates fail because of the strict comparison. A node equal to the integer maximum works because my bound starts at long max. For a very deep, skewed tree I'd switch to an iterative version to avoid a stack overflow.",
    },
    {
      title: "Follow-ups",
      say: "An alternative is an in order traversal, because a valid search tree produces strictly increasing values. I keep the previous value and fail as soon as the current one isn't bigger. Done iteratively with a stack, it also avoids recursion depth issues.",
      noteVi: "Cách khác: in-order traversal phải tăng nghiêm ngặt; làm iterative để tránh StackOverflow.",
    },
  ],
};

export default spec;

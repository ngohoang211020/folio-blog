import type { PlaygroundSpec } from "../types";

const spec: PlaygroundSpec = {
  slug: "lc-valid-parentheses",
  className: "Solution",
  starter: `class Solution {
    public boolean isValid(String s) {
        // TODO: return true if every bracket is closed by the same type, in the correct order
        return false;
    }
}
`,
  solution: `class Solution {
    public boolean isValid(String s) {
        if ((s.length() & 1) == 1) return false;
        Deque<Character> stack = new ArrayDeque<>();
        for (char c : s.toCharArray()) {
            if (c == '(') stack.push(')');
            else if (c == '[') stack.push(']');
            else if (c == '{') stack.push('}');
            else if (stack.isEmpty() || stack.pop() != c) return false;
        }
        return stack.isEmpty();
    }
}
`,
  cases: [
    {
      input: 's = "()"',
      run: 'return new Solution().isValid("()");',
      expected: "true",
    },
    {
      input: 's = "()[]{}"',
      run: 'return new Solution().isValid("()[]{}");',
      expected: "true",
    },
    {
      input: 's = "(]"',
      run: 'return new Solution().isValid("(]");',
      expected: "false",
    },
    {
      input: 's = "([])"',
      run: 'return new Solution().isValid("([])");',
      expected: "true",
    },
    {
      input: 's = "([)]"',
      run: 'return new Solution().isValid("([)]");',
      expected: "false",
    },
    {
      input: 's = "{[]}"',
      run: 'return new Solution().isValid("{[]}");',
      expected: "true",
    },
    {
      input: 's = "(("',
      run: 'return new Solution().isValid("((");',
      expected: "false",
    },
    {
      input: 's = "]"',
      run: 'return new Solution().isValid("]");',
      expected: "false",
    },
    {
      input: 's = "([{" x 3000 + "}])" x 3000 (deep nesting, length 18000)',
      run: `StringBuilder sb = new StringBuilder();
for (int i = 0; i < 3000; i++) sb.append("([{");
for (int i = 0; i < 3000; i++) sb.append("}])");
return new Solution().isValid(sb.toString());`,
      expected: "true",
      hidden: true,
    },
    {
      input: 's = "(" x 5000 + ")" x 4999 + "]" (mismatch at the very end)',
      run: `StringBuilder sb = new StringBuilder();
for (int i = 0; i < 5000; i++) sb.append('(');
for (int i = 0; i < 4999; i++) sb.append(')');
sb.append(']');
return new Solution().isValid(sb.toString());`,
      expected: "false",
      hidden: true,
    },
  ],
  hints: [
    "The most recently opened bracket must be the first one to close. Which data structure gives you 'last in, first out'?",
    "Push on every opening bracket; on a closing bracket, the top of the stack must match it.",
    "Push the expected closing character instead of the opening one, so a closer just compares with stack.pop(). Don't forget: empty stack on a closer is invalid, and the stack must be empty at the end.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "The string only has the six bracket characters, and it's valid if every opener is closed by the same type and in the right order. So nested pairs are fine, but crossed pairs like open paren, open square, close paren, close square are not. I'll treat an empty string as valid.",
      noteVi: "Chỉ có 6 ký tự ngoặc; ngoặc lồng nhau OK, ngoặc chéo nhau là sai.",
    },
    {
      title: "Brute force",
      say: "One brute force idea is to repeatedly delete adjacent matching pairs like open close paren until nothing changes, and check if the string ends up empty. That works, but each pass is O of n and I might need n over two passes, so it's O of n squared.",
      noteVi: "Xóa cặp '()' lặp đi lặp lại → O(n²).",
    },
    {
      title: "Key insight",
      say: "The bracket that was opened most recently has to be the first one closed. That's last in, first out, so a stack is the natural fit. A neat trick is to push the closer I expect, so checking a closing bracket is just one comparison.",
      noteVi: "LIFO → stack; push ký tự đóng mong đợi để so sánh trực tiếp.",
    },
    {
      title: "Algorithm",
      say: "I scan the string once. For an opening bracket, I push its matching closer. For a closing bracket, if the stack is empty or the popped value isn't this character, I return false. At the end I return whether the stack is empty. I can also return false right away if the length is odd.",
      code: `if (c == '(') stack.push(')');
else if (c == '[') stack.push(']');
else if (c == '{') stack.push('}');
else if (stack.isEmpty() || stack.pop() != c) return false;`,
      noteVi: "Dùng ArrayDeque thay cho Stack (legacy, synchronized).",
    },
    {
      title: "Dry run",
      say: "Take open curly, open square, close square, close curly. I push a close curly, then a close square. The close square matches the top, so I pop it. The close curly matches the next top, so I pop it too. The stack is empty, so it's valid. For open paren, open square, close paren, the top is a close square, which doesn't match, so I return false.",
      noteVi: "Ví dụ '([)]' sai ngay tại ký tự ')' vì top là ']'.",
    },
    {
      title: "Complexity",
      say: "It's one pass with constant work per character, so O of n time. In the worst case, like all opening brackets, the stack holds n characters, so O of n space.",
    },
    {
      title: "Edge cases",
      say: "A string that starts with a closer hits the empty stack check. A string with only openers passes the loop but fails the final empty check. Odd length strings can never be valid. And very deep nesting is fine because I use an explicit stack, not recursion.",
      noteVi: "Hai lỗi kinh điển: quên check stack rỗng khi gặp ngoặc đóng, quên check stack rỗng cuối cùng.",
    },
    {
      title: "Follow-ups",
      say: "If there were only one bracket type, I could replace the stack with a single counter and get O of one space. Related problems are generating all valid parentheses with backtracking, longest valid parentheses, and minimum removals to make a string valid.",
      noteVi: "Chỉ một loại ngoặc → dùng counter; bài liên quan: 22, 32, 1249.",
    },
  ],
};

export default spec;

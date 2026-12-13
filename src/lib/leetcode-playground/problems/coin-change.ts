import type { PlaygroundSpec } from "../types";

const spec: PlaygroundSpec = {
  slug: "lc-coin-change",
  className: "Solution",
  starter: `class Solution {
    public int coinChange(int[] coins, int amount) {
        // TODO: return the fewest coins that make up amount, or -1 if impossible
        return -1;
    }
}
`,
  solution: `class Solution {
    public int coinChange(int[] coins, int amount) {
        int[] dp = new int[amount + 1];
        Arrays.fill(dp, amount + 1); // acts as "infinity"
        dp[0] = 0;
        for (int a = 1; a <= amount; a++) {
            for (int c : coins) {
                if (c <= a) dp[a] = Math.min(dp[a], dp[a - c] + 1);
            }
        }
        return dp[amount] > amount ? -1 : dp[amount];
    }
}
`,
  cases: [
    {
      input: "coins = [1,2,5], amount = 11",
      run: "return new Solution().coinChange(new int[]{1, 2, 5}, 11);",
      expected: "3",
    },
    {
      input: "coins = [2], amount = 3",
      run: "return new Solution().coinChange(new int[]{2}, 3);",
      expected: "-1",
    },
    {
      input: "coins = [1], amount = 0",
      run: "return new Solution().coinChange(new int[]{1}, 0);",
      expected: "0",
    },
    {
      input: "coins = [1], amount = 2",
      run: "return new Solution().coinChange(new int[]{1}, 2);",
      expected: "2",
    },
    {
      input: "coins = [1,3,4], amount = 6",
      run: "return new Solution().coinChange(new int[]{1, 3, 4}, 6);",
      expected: "2",
    },
    {
      input: "coins = [2,5,10,1], amount = 27",
      run: "return new Solution().coinChange(new int[]{2, 5, 10, 1}, 27);",
      expected: "4",
    },
    {
      input: "coins = [186,419,83,408], amount = 6249",
      run: "return new Solution().coinChange(new int[]{186, 419, 83, 408}, 6249);",
      expected: "20",
    },
    {
      input: "coins = [2,4,6], amount = 9999",
      run: "return new Solution().coinChange(new int[]{2, 4, 6}, 9999);",
      expected: "-1",
      hidden: true,
    },
    {
      input: "coins = [7,13,29,101], amount = 10000",
      run: "return new Solution().coinChange(new int[]{7, 13, 29, 101}, 10000);",
      expected: "104",
      hidden: true,
    },
  ],
  hints: [
    "Always taking the biggest coin that fits fails for coins [1,3,4] and amount 6. Think about subproblems instead.",
    "Let dp[a] be the fewest coins that make amount a. How does dp[a] relate to dp[a - c] for a coin c?",
    "dp[0] = 0 and dp[a] = 1 + min(dp[a - c]) over coins c <= a. Fill a from 1 up to amount, using amount + 1 as infinity.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "So I have unlimited coins of each denomination, and I want the fewest coins that sum exactly to the amount, or minus one if it can't be done. An amount of zero needs zero coins. Coins are positive, and the amount is up to about ten thousand, right?",
      noteVi: "Hỏi rõ: số coin không giới hạn, amount = 0 → 0, không làm được → -1.",
    },
    {
      title: "Brute force",
      say: "A first idea is greedy, always taking the largest coin that fits. But with coins one, three and four and amount six, greedy picks four, one, one, which is three coins, while three plus three is only two. Trying every combination recursively is correct but exponential, because the same remaining amounts get solved over and over.",
      noteVi: "Greedy sai với [1,3,4], amount 6. Đệ quy thuần thì exponential do lặp subproblem.",
    },
    {
      title: "Key insight",
      say: "The answer for an amount only depends on the answers for smaller amounts. If the last coin I use is c, then the rest is the best way to make amount minus c. So I define dp of a as the fewest coins for amount a, and dp of a is one plus the minimum of dp of a minus c over all coins that fit.",
      noteVi: "State dp[a] = số coin ít nhất cho amount a; recurrence dp[a] = 1 + min(dp[a - c]).",
    },
    {
      title: "Algorithm",
      say: "I build the table bottom up. I fill it with amount plus one as a stand in for infinity, set dp of zero to zero, then for each amount from one up, I try every coin. At the end, if dp of amount is still bigger than amount, it's unreachable and I return minus one.",
      code: `Arrays.fill(dp, amount + 1);
dp[0] = 0;
for (int a = 1; a <= amount; a++)
    for (int c : coins)
        if (c <= a) dp[a] = Math.min(dp[a], dp[a - c] + 1);`,
      noteVi: "Dùng amount + 1 làm infinity để tránh overflow khi cộng 1.",
    },
    {
      title: "Dry run",
      say: "Take coins one, three, four and amount six. dp of one is one, dp of two is two, dp of three is one using the three coin, and dp of four is one using the four coin. dp of five is two, four plus one. dp of six is one plus the minimum of dp of five, dp of three and dp of two, which is one plus one, so two.",
      noteVi: "Chạy tay [1,3,4], amount 6 → dp[6] = 2 (3 + 3).",
    },
    {
      title: "Complexity",
      say: "There are amount plus one states and I try every coin at each one, so it's O of amount times the number of coins in time, and O of amount extra space for the table.",
    },
    {
      title: "Edge cases",
      say: "Amount zero returns zero right away from the base case. If no coin divides the amount, like only even coins with an odd amount, every entry stays at infinity and I return minus one. Using amount plus one instead of the max integer avoids overflow when I add one.",
      noteVi: "Edge: amount 0, không reachable, tránh overflow Integer.MAX_VALUE + 1.",
    },
    {
      title: "Follow-ups",
      say: "I could also write it top down with memoization, which is the same recurrence. If they ask for the number of ways instead of the minimum, that's Coin Change two, where I loop over coins on the outside so each combination is counted once. And a breadth first search over amounts also finds the minimum, since each edge is one coin.",
      noteVi: "Follow-up: memoization top-down, Coin Change II (đếm số cách, loop coin ở ngoài), BFS.",
    },
  ],
};

export default spec;

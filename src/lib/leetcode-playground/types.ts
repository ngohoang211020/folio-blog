/**
 * LeetCode playground specs: starter code, test cases and a spoken walkthrough per problem.
 *
 * Code runs in the browser on a Java 21 JVM (CheerpJ) with its built-in javac. Users may write
 * any Java 21; the spec snippets (starter, solution, case bodies) are kept Java 8-compatible so
 * they read like classic LeetCode Java.
 *
 * Keep spec files free of runtime imports (`import type` only): scripts/check-playground.mjs
 * loads them directly with Node's type stripping.
 */

/** How the actual value is compared with the expected one (both are first canonicalised). */
export type CompareMode =
  /** canonical strings must be equal (arrays/lists keep order) */
  | "exact"
  /** top-level elements in any order, e.g. Two Sum indices, Top K */
  | "unordered"
  /** each inner list sorted, then the outer list sorted, e.g. Group Anagrams */
  | "unorderedDeep"
  /** numbers within 1e-5 */
  | "double";

export interface PlaygroundCase {
  /** Human readable input shown in the UI, LeetCode style: `nums = [2,7,11,15], target = 9`. */
  input: string;
  /**
   * Java statements that call the user's code and `return` the actual value (boxed / any Object).
   * Helpers available: `H.list(1,2,3)` → ListNode, `H.tree(1,null,2)` → TreeNode (level order),
   * `H.lists(...)`, `H.ints(...)`, `H.grid("11","01")` → char[][], plus everything in java.util.
   */
  run: string;
  /** Java expression with the expected value, e.g. `new int[]{0, 1}`. */
  expected: string;
  compare?: CompareMode;
  /** Hidden cases count for the verdict but show only pass/fail until revealed. */
  hidden?: boolean;
  /** Per-case time limit in ms (default 3000). */
  timeoutMs?: number;
}

export interface WalkthroughStep {
  /** Short label, e.g. "Clarify", "Brute force", "Key insight", "Dry run", "Complexity". */
  title: string;
  /** What you say to the interviewer, in natural spoken US English (read aloud by TTS). */
  say: string;
  /** Optional one-line Vietnamese note to help understanding (not read aloud). */
  noteVi?: string;
  /** Optional small Java snippet to show with this step. */
  code?: string;
}

export interface PlaygroundSpec {
  /** Must match the interview question slug, e.g. `lc-two-sum`. */
  slug: string;
  /** Top-level class the user writes (`Solution`, `LRUCache`, `FooBar`...). */
  className: string;
  /** Editor starter code. `import java.util.*` etc. are added automatically. */
  starter: string;
  /** Reference solution; used by "Show solution" and by the check script. */
  solution: string;
  cases: PlaygroundCase[];
  /** Interview-style narration, 6–9 steps. */
  walkthrough: WalkthroughStep[];
  /** Progressive hints, shown one at a time. */
  hints?: string[];
}

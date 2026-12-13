import type { PlaygroundSpec } from "./types";
import binaryTreeLevelOrder from "./problems/binary-tree-level-order";
import coinChange from "./problems/coin-change";
import courseSchedule from "./problems/course-schedule";
import kthLargest from "./problems/kth-largest";
import longestConsecutiveSequence from "./problems/longest-consecutive-sequence";
import longestSubstring from "./problems/longest-substring";
import lruCache from "./problems/lru-cache";
import mergeIntervals from "./problems/merge-intervals";
import mergeKSortedLists from "./problems/merge-k-sorted-lists";
import numberOfIslands from "./problems/number-of-islands";
import printFoobarAlternately from "./problems/print-foobar-alternately";
import productExceptSelf from "./problems/product-except-self";
import searchRotatedSortedArray from "./problems/search-rotated-sorted-array";
import slidingWindowMaximum from "./problems/sliding-window-maximum";
import topKFrequent from "./problems/top-k-frequent";
import twoSum from "./problems/two-sum";
import validParentheses from "./problems/valid-parentheses";
import validateBst from "./problems/validate-bst";

const SPECS: PlaygroundSpec[] = [
  binaryTreeLevelOrder,
  coinChange,
  courseSchedule,
  kthLargest,
  longestConsecutiveSequence,
  longestSubstring,
  lruCache,
  mergeIntervals,
  mergeKSortedLists,
  numberOfIslands,
  printFoobarAlternately,
  productExceptSelf,
  searchRotatedSortedArray,
  slidingWindowMaximum,
  topKFrequent,
  twoSum,
  validParentheses,
  validateBst,
];

const BY_SLUG = new Map(SPECS.map((s) => [s.slug, s]));

export function getPlaygroundSpec(slug: string): PlaygroundSpec | null {
  return BY_SLUG.get(slug) ?? null;
}

/** Slugs of problems that have a runnable playground. */
export const PLAYGROUND_SLUGS: string[] = SPECS.map((s) => s.slug);

export type { PlaygroundSpec } from "./types";

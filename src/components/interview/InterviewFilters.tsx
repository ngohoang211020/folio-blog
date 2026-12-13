"use client";

import React from "react";
import { Search } from "lucide-react";
import type { InterviewDifficulty, InterviewMark, InterviewQuestionMeta } from "@/lib/types";
import type { InterviewStrings } from "./interview-i18n";

export type StatusFilter = "all" | "new" | "known" | "review";

export interface FilterState {
  query: string;
  difficulty: InterviewDifficulty | "all";
  status: StatusFilter;
}

export const EMPTY_FILTERS: FilterState = { query: "", difficulty: "all", status: "all" };

export function applyFilters(
  list: InterviewQuestionMeta[],
  f: FilterState,
  marks: Record<string, InterviewMark>
): InterviewQuestionMeta[] {
  const q = f.query.trim().toLowerCase();
  return list.filter((item) => {
    if (f.difficulty !== "all" && item.difficulty !== f.difficulty) return false;
    const mark = marks[item.slug];
    if (f.status === "new" && mark) return false;
    if ((f.status === "known" || f.status === "review") && mark !== f.status) return false;
    if (q) {
      const hay = `${item.title} ${item.tags.join(" ")} ${item.spokenAnswer}`.toLowerCase();
      if (!hay.includes(q)) return false;
    }
    return true;
  });
}

export function FilterBar({
  value,
  onChange,
  count,
  s,
}: {
  value: FilterState;
  onChange: (next: FilterState) => void;
  count: number;
  s: InterviewStrings;
}) {
  const select =
    "rounded-lg border border-[var(--border)] bg-[var(--bg)] px-2 py-1.5 text-sm text-[var(--ink)]";
  return (
    <div className="mb-5 flex flex-wrap items-center gap-2">
      <label className="relative min-w-[200px] flex-1">
        <Search className="pointer-events-none absolute left-2.5 top-1/2 h-3.5 w-3.5 -translate-y-1/2 text-[var(--ink-muted)]" />
        <input
          value={value.query}
          onChange={(e) => onChange({ ...value, query: e.target.value })}
          placeholder={s.searchPlaceholder}
          className="w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] py-1.5 pl-8 pr-3 text-sm text-[var(--ink)] outline-none focus:border-[var(--accent)]"
        />
      </label>
      <select
        value={value.difficulty}
        onChange={(e) =>
          onChange({ ...value, difficulty: e.target.value as InterviewDifficulty | "all" })
        }
        aria-label={s.difficulty}
        className={select}
      >
        <option value="all">
          {s.difficulty}: {s.any}
        </option>
        <option value="easy">{s.easy}</option>
        <option value="medium">{s.medium}</option>
        <option value="hard">{s.hard}</option>
      </select>
      <select
        value={value.status}
        onChange={(e) => onChange({ ...value, status: e.target.value as StatusFilter })}
        aria-label={s.status}
        className={select}
      >
        <option value="all">
          {s.status}: {s.statusAll}
        </option>
        <option value="new">{s.statusNew}</option>
        <option value="review">{s.statusReview}</option>
        <option value="known">{s.statusKnown}</option>
      </select>
      <span className="text-xs text-[var(--ink-muted)]">
        {count} {s.questions}
      </span>
    </div>
  );
}

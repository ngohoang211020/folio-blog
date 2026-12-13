"use client";

import React, { useCallback, useEffect, useMemo, useRef, useState } from "react";
import Link from "next/link";
import { ChevronDown, ChevronRight, Code2, GraduationCap, Inbox, MessagesSquare } from "lucide-react";
import { INTERVIEW_GROUPS, QUESTION_TOPICS } from "@/lib/interview-topics";
import type { InterviewMark, InterviewQuestionMeta } from "@/lib/types";
import { useAccount } from "../AccountProvider";
import { useLocale } from "../LocaleProvider";
import { interviewStrings } from "./interview-i18n";
import { useInterviewMarks } from "./useInterviewMarks";

export interface ShellActive {
  section: "questions" | "leetcode" | "inbox";
  topic?: string;
  pattern?: string;
}

function Progress({ done, total }: { done: number; total: number }) {
  const pct = total ? Math.round((done / total) * 100) : 0;
  return (
    <span className="interview-nav-count flex items-center gap-1.5">
      <span
        className={`w-9 text-right font-mono text-[0.625rem] ${
          pct === 100 ? "font-bold text-emerald-600" : "text-[var(--ink-muted)]"
        }`}
      >
        {done}/{total}
      </span>
    </span>
  );
}

function knownOf(list: InterviewQuestionMeta[], marks: Record<string, InterviewMark>) {
  return list.filter((q) => marks[q.slug] === "known").length;
}

export function topPatterns(questions: InterviewQuestionMeta[]): [string, number][] {
  const counts = new Map<string, number>();
  for (const q of questions) {
    if (q.kind !== "coding") continue;
    for (const t of q.tags) counts.set(t, (counts.get(t) ?? 0) + 1);
  }
  return [...counts.entries()].sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0]));
}

const COLLAPSE_KEY = "folio-interview-collapsed";

/** Which sidebar sections are collapsed, persisted in localStorage. */
function useCollapsed() {
  const [collapsed, setCollapsed] = useState<Record<string, boolean>>({});
  useEffect(() => {
    try {
      const raw = window.localStorage.getItem(COLLAPSE_KEY);
      if (raw) setCollapsed(JSON.parse(raw) as Record<string, boolean>);
    } catch {
      /* ignore */
    }
  }, []);
  const toggle = useCallback((key: string) => {
    setCollapsed((prev) => {
      const next = { ...prev, [key]: !prev[key] };
      try {
        window.localStorage.setItem(COLLAPSE_KEY, JSON.stringify(next));
      } catch {
        /* ignore */
      }
      return next;
    });
  }, []);
  return { collapsed, toggle };
}

function CollapseToggle({
  open,
  onClick,
  label,
}: {
  open: boolean;
  onClick: () => void;
  label: string;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      aria-expanded={open}
      aria-label={label}
      title={label}
      className="flex h-6 w-6 shrink-0 items-center justify-center rounded-md text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
    >
      <ChevronRight className={`h-3.5 w-3.5 transition-transform ${open ? "rotate-90" : ""}`} />
    </button>
  );
}

function SidebarNav({
  questions,
  active,
  draftCount,
  onNavigate,
}: {
  questions: InterviewQuestionMeta[];
  active: ShellActive;
  draftCount?: number;
  onNavigate?: () => void;
}) {
  const { locale } = useLocale();
  const s = interviewStrings(locale);
  const { marks } = useInterviewMarks();
  const { user } = useAccount();
  const { collapsed, toggle } = useCollapsed();

  const concepts = useMemo(() => questions.filter((q) => q.kind !== "coding"), [questions]);
  const coding = useMemo(() => questions.filter((q) => q.kind === "coding"), [questions]);
  const patterns = useMemo(() => topPatterns(questions), [questions]);
  const activeGroup = active.topic
    ? QUESTION_TOPICS.find((t) => t.slug === active.topic)?.group
    : undefined;
  // The section holding the current page always stays open.
  const isOpen = (key: string, holdsActive = false) => holdsActive || !collapsed[key];

  const item = (isActive: boolean) =>
    `flex min-w-0 flex-1 items-center gap-2 rounded-lg px-2.5 py-1.5 text-[0.8125rem] transition-colors ${
      isActive
        ? "bg-[var(--accent-soft)] font-semibold text-[var(--accent)]"
        : "text-[var(--ink)] hover:bg-[var(--surface-soft)]"
    }`;

  const questionsOpen = isOpen("questions", active.section === "questions" && !!active.topic);
  const leetcodeOpen = isOpen("leetcode", active.section === "leetcode" && !!active.pattern);

  return (
    <nav className="space-y-5 text-sm">
      <div>
        <div className="flex items-center gap-0.5">
          <CollapseToggle
            open={questionsOpen}
            onClick={() => toggle("questions")}
            label={questionsOpen ? s.collapse : s.expand}
          />
          <Link
            href="/interview"
            onClick={onNavigate}
            className={item(active.section === "questions" && !active.topic)}
          >
            <MessagesSquare className="h-4 w-4 shrink-0" />
            <span className="truncate font-semibold">{s.navQuestions}</span>
            <Progress done={knownOf(concepts, marks)} total={concepts.length} />
          </Link>
        </div>
        {questionsOpen && (
          <div className="interview-nav-sub mt-2 space-y-2">
            {INTERVIEW_GROUPS.map((g) => {
              const topics = QUESTION_TOPICS.filter((t) => t.group === g.slug);
              if (topics.length === 0) return null;
              const groupList = concepts.filter((q) => topics.some((t) => t.slug === q.topic));
              const open = isOpen(`group:${g.slug}`, activeGroup === g.slug);
              return (
                <div key={g.slug}>
                  <button
                    type="button"
                    onClick={() => toggle(`group:${g.slug}`)}
                    aria-expanded={open}
                    className="flex w-full items-center gap-1 rounded-md px-1.5 py-1 text-left font-mono text-[0.625rem] font-bold uppercase tracking-widest text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
                  >
                    <ChevronRight
                      className={`h-3 w-3 shrink-0 transition-transform ${open ? "rotate-90" : ""}`}
                    />
                    <span className="truncate">{g.label[locale]}</span>
                    <span className="interview-nav-count font-normal normal-case tracking-normal">
                      {knownOf(groupList, marks)}/{groupList.length}
                    </span>
                  </button>
                  {open &&
                    topics.map((t) => {
                      const list = concepts.filter((q) => q.topic === t.slug);
                      return (
                        <Link
                          key={t.slug}
                          href={`/interview?topic=${t.slug}`}
                          onClick={onNavigate}
                          className={item(active.section === "questions" && active.topic === t.slug)}
                        >
                          <span
                            className="h-2 w-2 shrink-0 rounded-full"
                            style={{ backgroundColor: t.color }}
                          />
                          <span className="truncate">{t.label[locale]}</span>
                          <Progress done={knownOf(list, marks)} total={list.length} />
                        </Link>
                      );
                    })}
                </div>
              );
            })}
          </div>
        )}
      </div>

      <div>
        <div className="flex items-center gap-0.5">
          <CollapseToggle
            open={leetcodeOpen}
            onClick={() => toggle("leetcode")}
            label={leetcodeOpen ? s.collapse : s.expand}
          />
          <Link
            href="/interview/leetcode"
            onClick={onNavigate}
            className={item(active.section === "leetcode" && !active.pattern)}
          >
            <Code2 className="h-4 w-4 shrink-0" />
            <span className="truncate font-semibold">{s.navLeetcode}</span>
            <Progress done={knownOf(coding, marks)} total={coding.length} />
          </Link>
        </div>
        {leetcodeOpen && (
          <div className="interview-nav-sub mt-2">
            <div className="mb-1 px-2.5 font-mono text-[0.625rem] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
              {s.patterns}
            </div>
            {patterns.map(([tag, count]) => (
              <Link
                key={tag}
                href={`/interview/leetcode?pattern=${encodeURIComponent(tag)}`}
                onClick={onNavigate}
                className={item(active.section === "leetcode" && active.pattern === tag)}
              >
                <span className="truncate">#{tag}</span>
                <span className="interview-nav-count font-mono text-[0.625rem] text-[var(--ink-muted)]">
                  {count}
                </span>
              </Link>
            ))}
          </div>
        )}
      </div>

      {user?.isAdmin && (
        <div className="flex items-center gap-0.5 pl-[1.625rem]">
          <Link
            href="/interview/inbox"
            onClick={onNavigate}
            className={item(active.section === "inbox")}
          >
            <Inbox className="h-4 w-4 shrink-0" />
            <span className="truncate font-semibold">{s.navInbox}</span>
            {draftCount ? (
              <span className="interview-nav-count rounded-full bg-[var(--accent)] px-1.5 font-mono text-[0.625rem] font-bold text-white">
                {draftCount}
              </span>
            ) : null}
          </Link>
        </div>
      )}
    </nav>
  );
}

const SIDEBAR_KEY = "folio-interview-sidebar-w";
const SIDEBAR_DEFAULT = 272;
const SIDEBAR_MIN = 200;
const SIDEBAR_MAX = 480;
const clampWidth = (w: number) => Math.min(SIDEBAR_MAX, Math.max(SIDEBAR_MIN, Math.round(w)));

/** Drag-to-resize sidebar width, persisted in localStorage. */
function useSidebarWidth() {
  const [width, setWidth] = useState(SIDEBAR_DEFAULT);
  const [dragging, setDragging] = useState(false);
  const layoutRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const saved = Number(window.localStorage.getItem(SIDEBAR_KEY));
    if (saved) setWidth(clampWidth(saved));
  }, []);

  const commit = useCallback((w: number) => {
    const next = clampWidth(w);
    setWidth(next);
    try {
      window.localStorage.setItem(SIDEBAR_KEY, String(next));
    } catch {
      /* storage full / private mode */
    }
  }, []);

  const onPointerDown = useCallback(
    (e: React.PointerEvent<HTMLDivElement>) => {
      if (e.button !== 0) return;
      e.preventDefault();
      const left = layoutRef.current?.getBoundingClientRect().left ?? 0;
      const handle = e.currentTarget;
      handle.setPointerCapture(e.pointerId);
      setDragging(true);
      let last = width;
      const move = (ev: PointerEvent) => {
        last = clampWidth(ev.clientX - left);
        setWidth(last);
      };
      const up = () => {
        handle.removeEventListener("pointermove", move);
        handle.removeEventListener("pointerup", up);
        handle.removeEventListener("pointercancel", up);
        setDragging(false);
        commit(last);
      };
      handle.addEventListener("pointermove", move);
      handle.addEventListener("pointerup", up);
      handle.addEventListener("pointercancel", up);
    },
    [width, commit]
  );

  const onKeyDown = useCallback(
    (e: React.KeyboardEvent<HTMLDivElement>) => {
      const step = e.shiftKey ? 48 : 16;
      if (e.key === "ArrowLeft") commit(width - step);
      else if (e.key === "ArrowRight") commit(width + step);
      else if (e.key === "Home") commit(SIDEBAR_MIN);
      else if (e.key === "End") commit(SIDEBAR_MAX);
      else return;
      e.preventDefault();
    },
    [width, commit]
  );

  const reset = useCallback(() => commit(SIDEBAR_DEFAULT), [commit]);

  return { width, dragging, layoutRef, onPointerDown, onKeyDown, reset };
}

export function InterviewShell({
  questions,
  active,
  activeLabel,
  draftCount,
  children,
}: {
  questions: InterviewQuestionMeta[];
  active: ShellActive;
  activeLabel?: string;
  /** Unreviewed Interview Radar drafts, shown as a badge on "Radar inbox". */
  draftCount?: number;
  children: React.ReactNode;
}) {
  const { locale } = useLocale();
  const s = interviewStrings(locale);
  const [mobileOpen, setMobileOpen] = useState(false);
  const sidebar = useSidebarWidth();

  return (
    <div className="mx-auto max-w-7xl px-4 py-6 pb-24 sm:px-6 lg:px-8 lg:py-8">
      {/* Mobile: section switch + collapsible menu */}
      <div className="interview-mobile-nav mb-5">
        <div className="mb-2 grid grid-cols-2 gap-1 rounded-xl border border-[var(--border)] bg-[var(--surface)] p-1">
          {(["questions", "leetcode"] as const).map((sec) => (
            <Link
              key={sec}
              href={sec === "questions" ? "/interview" : "/interview/leetcode"}
              className={`flex items-center justify-center gap-1.5 rounded-lg py-1.5 text-xs font-semibold ${
                active.section === sec
                  ? "bg-[var(--accent)] text-white"
                  : "text-[var(--ink-muted)]"
              }`}
            >
              {sec === "questions" ? (
                <MessagesSquare className="h-3.5 w-3.5" />
              ) : (
                <Code2 className="h-3.5 w-3.5" />
              )}
              {sec === "questions" ? s.navQuestions : s.navLeetcode}
            </Link>
          ))}
        </div>
        <button
          type="button"
          onClick={() => setMobileOpen((v) => !v)}
          className="flex w-full items-center justify-between rounded-xl border border-[var(--border)] bg-[var(--surface)] px-3 py-2 text-sm text-[var(--ink)]"
        >
          <span className="truncate">
            <span className="text-[var(--ink-muted)]">{s.menu}: </span>
            <span className="font-semibold">{activeLabel}</span>
          </span>
          <ChevronDown className={`h-4 w-4 transition-transform ${mobileOpen ? "rotate-180" : ""}`} />
        </button>
        {mobileOpen && (
          <div className="paper-card mt-2 max-h-[60vh] overflow-y-auto rounded-xl p-3">
            <SidebarNav
              questions={questions}
              active={active}
              draftCount={draftCount}
              onNavigate={() => setMobileOpen(false)}
            />
          </div>
        )}
      </div>

      <div
        ref={sidebar.layoutRef}
        className="interview-layout"
        data-resizing={sidebar.dragging || undefined}
        style={{ ["--interview-sidebar-w" as string]: `${sidebar.width}px` } as React.CSSProperties}
      >
        <aside className="interview-sidebar">
          <div>
            <Link
              href="/interview"
              className="mb-4 flex items-center gap-2 px-2.5 font-mono text-[0.6875rem] font-bold uppercase tracking-widest text-[var(--accent)]"
            >
              <GraduationCap className="h-4 w-4" />
              {s.eyebrow}
            </Link>
            <SidebarNav questions={questions} active={active} draftCount={draftCount} />
          </div>
        </aside>
        <div
          role="separator"
          aria-orientation="vertical"
          aria-label={s.resizeSidebar}
          aria-valuemin={SIDEBAR_MIN}
          aria-valuemax={SIDEBAR_MAX}
          aria-valuenow={sidebar.width}
          tabIndex={0}
          title={s.resizeSidebar}
          className="interview-resizer"
          data-dragging={sidebar.dragging || undefined}
          onPointerDown={sidebar.onPointerDown}
          onKeyDown={sidebar.onKeyDown}
          onDoubleClick={sidebar.reset}
        />
        <div className="min-w-0">{children}</div>
      </div>
    </div>
  );
}

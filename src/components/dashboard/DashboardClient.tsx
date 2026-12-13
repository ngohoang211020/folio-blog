"use client";

import React, { useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import {
  BookOpenCheck,
  CalendarCheck,
  Code2,
  Flame,
  LayoutDashboard,
  LogIn,
  MessagesSquare,
} from "lucide-react";
import { INTERVIEW_GROUPS, QUESTION_TOPICS } from "@/lib/interview-topics";
import type { InterviewKind, InterviewTopic } from "@/lib/types";
import type { ActivityEvent, InterviewMarkEntry } from "@/lib/user-activity";
import { useAccount } from "../AccountProvider";
import { useLocale } from "../LocaleProvider";

export interface DashboardData {
  displayName: string;
  events: ActivityEvent[];
  marks: Record<string, InterviewMarkEntry>;
  questions: { slug: string; title: string; topic: InterviewTopic; kind: InterviewKind }[];
  postTitles: Record<string, string>;
  totalPosts: number;
  readPosts: number;
}

const STR = {
  en: {
    title: "My dashboard",
    hi: (n: string) => `Hi ${n}. Here's what you've been doing.`,
    signInTitle: "Sign in to see your progress",
    signInBody:
      "Reading progress, interview questions you've practiced and LeetCode you've solved are saved to your account.",
    signIn: "Sign in",
    today: "Today",
    postsToday: "Posts read",
    interviewToday: "Interview questions",
    leetcodeToday: "LeetCode solved",
    streak: "Day streak",
    longest: (n: number) => `best ${n}`,
    last30: "Last 30 days",
    activeDays: (n: number) => `${n} active day${n === 1 ? "" : "s"}`,
    noActivity: "No activity",
    posts: "posts",
    questions: "questions",
    solved: "LeetCode",
    overall: "Overall",
    postsRead: "Posts read",
    interviewKnown: "Interview questions known",
    toReview: (n: number) => `${n} to review`,
    leetcodeKnown: "LeetCode solved",
    byTopic: "Interview progress by group",
    todayList: "Read today",
    nothingToday: "Nothing yet today.",
    recent: "Recent activity",
    empty: "No activity yet. Read a post or tick a question and it will show up here.",
    kinds: {
      post_view: "Opened",
      post_read: "Finished",
      chapter_view: "Opened chapter",
      chapter_read: "Finished chapter",
      interview_mark: "Marked",
      interview_practice: "Practiced",
    } as Record<string, string>,
    known: "known",
    review: "review",
  },
  vi: {
    title: "Bảng tiến độ",
    hi: (n: string) => `Chào ${n}. Đây là những gì bạn đã làm.`,
    signInTitle: "Đăng nhập để xem tiến độ",
    signInBody:
      "Tiến độ đọc bài, câu phỏng vấn đã luyện và LeetCode đã giải được lưu vào tài khoản của bạn.",
    signIn: "Đăng nhập",
    today: "Hôm nay",
    postsToday: "Bài đã đọc",
    interviewToday: "Câu phỏng vấn",
    leetcodeToday: "LeetCode đã giải",
    streak: "Ngày liên tiếp",
    longest: (n: number) => `kỷ lục ${n}`,
    last30: "30 ngày qua",
    activeDays: (n: number) => `${n} ngày có hoạt động`,
    noActivity: "Không có hoạt động",
    posts: "bài",
    questions: "câu",
    solved: "LeetCode",
    overall: "Tổng quan",
    postsRead: "Bài đã đọc",
    interviewKnown: "Câu phỏng vấn đã thuộc",
    toReview: (n: number) => `${n} cần ôn lại`,
    leetcodeKnown: "LeetCode đã giải",
    byTopic: "Tiến độ phỏng vấn theo nhóm",
    todayList: "Đã đọc hôm nay",
    nothingToday: "Hôm nay chưa đọc bài nào.",
    recent: "Hoạt động gần đây",
    empty: "Chưa có hoạt động. Đọc một bài hoặc tick một câu hỏi là sẽ hiện ở đây.",
    kinds: {
      post_view: "Mở bài",
      post_read: "Đọc xong",
      chapter_view: "Mở chương",
      chapter_read: "Đọc xong chương",
      interview_mark: "Đánh dấu",
      interview_practice: "Luyện",
    } as Record<string, string>,
    known: "đã thuộc",
    review: "cần ôn",
  },
};

/** Local calendar day (the viewer's time zone), e.g. 2026-12-13. */
function dayKey(d: Date): string {
  const y = d.getFullYear();
  const m = String(d.getMonth() + 1).padStart(2, "0");
  const day = String(d.getDate()).padStart(2, "0");
  return `${y}-${m}-${day}`;
}

function addDays(d: Date, n: number): Date {
  const out = new Date(d);
  out.setDate(out.getDate() + n);
  return out;
}

interface DayStats {
  posts: Set<string>;
  interview: Set<string>;
  leetcode: Set<string>;
}

function emptyDay(): DayStats {
  return { posts: new Set(), interview: new Set(), leetcode: new Set() };
}

function StatTile({
  icon: Icon,
  label,
  value,
  sub,
}: {
  icon: React.ComponentType<{ className?: string }>;
  label: string;
  value: React.ReactNode;
  sub?: string;
}) {
  return (
    <div className="paper-card rounded-xl p-4">
      <div className="flex items-center gap-1.5 text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
        <Icon className="h-3.5 w-3.5 text-[var(--accent)]" />
        {label}
      </div>
      <div className="mt-1 font-serif text-3xl font-bold tabular-nums text-[var(--ink)]">{value}</div>
      {sub && <div className="mt-0.5 text-xs text-[var(--ink-muted)]">{sub}</div>}
    </div>
  );
}

function Meter({ done, total }: { done: number; total: number }) {
  const pct = total ? Math.round((done / total) * 100) : 0;
  return (
    <div className="flex items-center gap-2">
      <div
        className="h-2 flex-1 overflow-hidden rounded-full bg-[var(--surface-soft)]"
        role="meter"
        aria-valuemin={0}
        aria-valuemax={total}
        aria-valuenow={done}
      >
        <div className="h-full rounded-full bg-[var(--accent)]" style={{ width: `${pct}%` }} />
      </div>
      <span className="w-16 text-right font-mono text-[0.6875rem] tabular-nums text-[var(--ink-muted)]">
        {done}/{total}
      </span>
    </div>
  );
}

export function DashboardClient({ data }: { data: DashboardData | null }) {
  const { locale } = useLocale();
  const s = STR[locale === "vi" ? "vi" : "en"];
  const { user, loading, openAuthModal } = useAccount();
  const router = useRouter();
  const [hover, setHover] = useState<number | null>(null);

  // Signed in from this page (or signed out): reload the server data.
  useEffect(() => {
    if (!loading && Boolean(user) !== Boolean(data)) router.refresh();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [user?.id, loading]);

  const computed = useMemo(() => {
    if (!data) return null;
    const qBySlug = new Map(data.questions.map((q) => [q.slug, q]));
    const days = new Map<string, DayStats>();
    const day = (k: string) => {
      let v = days.get(k);
      if (!v) days.set(k, (v = emptyDay()));
      return v;
    };

    for (const e of data.events) {
      const k = dayKey(new Date(e.at));
      if (e.kind === "post_view" || e.kind === "post_read") {
        day(k).posts.add(e.ref);
      } else if (e.kind === "interview_mark" || e.kind === "interview_practice") {
        const q = qBySlug.get(e.ref);
        if (q?.kind === "coding") {
          if (e.kind === "interview_mark" && e.detail === "known") day(k).leetcode.add(e.ref);
        } else {
          day(k).interview.add(e.ref);
        }
      } else if (e.kind === "chapter_view" || e.kind === "chapter_read") {
        day(k).posts.add(e.ref);
      }
    }

    const today = new Date();
    const todayKey = dayKey(today);
    const total = (d?: DayStats) => (d ? d.posts.size + d.interview.size + d.leetcode.size : 0);

    // Streak: consecutive active days ending today (or yesterday if today is still empty).
    let streak = 0;
    let cursor = total(days.get(todayKey)) > 0 ? today : addDays(today, -1);
    while (total(days.get(dayKey(cursor))) > 0) {
      streak += 1;
      cursor = addDays(cursor, -1);
    }
    let longest = 0;
    let run = 0;
    const sortedKeys = [...days.keys()].sort();
    let prev: string | null = null;
    for (const k of sortedKeys) {
      if (total(days.get(k)) === 0) continue;
      const expected = prev ? dayKey(addDays(new Date(`${prev}T12:00:00`), 1)) : null;
      run = prev && expected === k ? run + 1 : 1;
      longest = Math.max(longest, run);
      prev = k;
    }

    const last30 = Array.from({ length: 30 }, (_, i) => {
      const d = addDays(today, i - 29);
      const k = dayKey(d);
      const st = days.get(k);
      return {
        key: k,
        label: d.toLocaleDateString(locale === "vi" ? "vi-VN" : "en-US", { month: "short", day: "numeric" }),
        posts: st?.posts.size ?? 0,
        interview: st?.interview.size ?? 0,
        leetcode: st?.leetcode.size ?? 0,
      };
    });
    const max30 = Math.max(1, ...last30.map((d) => d.posts + d.interview + d.leetcode));

    const concepts = data.questions.filter((q) => q.kind !== "coding");
    const coding = data.questions.filter((q) => q.kind === "coding");
    const known = (list: typeof data.questions) =>
      list.filter((q) => data.marks[q.slug]?.mark === "known").length;
    const reviewCount = concepts.filter((q) => data.marks[q.slug]?.mark === "review").length;

    const groups = INTERVIEW_GROUPS.map((g) => {
      const topics = QUESTION_TOPICS.filter((t) => t.group === g.slug).map((t) => t.slug);
      const list = concepts.filter((q) => topics.includes(q.topic));
      return { slug: g.slug, label: g.label[locale === "vi" ? "vi" : "en"], done: known(list), total: list.length };
    }).filter((g) => g.total > 0);

    const todayPosts = [...(days.get(todayKey)?.posts ?? [])].filter((r) => r.startsWith("post:"));

    const recent = [...data.events].reverse().slice(0, 15);

    return {
      qBySlug,
      today: days.get(todayKey) ?? emptyDay(),
      streak,
      longest,
      last30,
      max30,
      activeDays30: last30.filter((d) => d.posts + d.interview + d.leetcode > 0).length,
      conceptsKnown: known(concepts),
      conceptsTotal: concepts.length,
      codingKnown: known(coding),
      codingTotal: coding.length,
      reviewCount,
      groups,
      todayPosts,
      recent,
    };
  }, [data, locale]);

  if (!data || !computed) {
    return (
      <div className="mx-auto max-w-xl px-4 py-16 text-center">
        <LayoutDashboard className="mx-auto h-10 w-10 text-[var(--accent)]" />
        <h1 className="mt-4 font-serif text-3xl font-bold text-[var(--ink)]">{s.signInTitle}</h1>
        <p className="mt-2 text-sm text-[var(--ink-muted)]">{s.signInBody}</p>
        <button
          type="button"
          onClick={() => openAuthModal("login")}
          className="mt-6 inline-flex items-center gap-1.5 rounded-lg border border-black/15 bg-[var(--accent)] px-4 py-2 text-sm font-semibold text-white shadow-[2px_2px_0_0_var(--shadow-color)] hover:bg-[var(--accent-hover)]"
        >
          <LogIn className="h-4 w-4" />
          {s.signIn}
        </button>
      </div>
    );
  }

  const refLink = (ref: string): { href: string; title: string } => {
    if (ref.startsWith("post:")) {
      const slug = ref.slice(5);
      return { href: `/posts/${slug}`, title: data.postTitles[slug] ?? slug };
    }
    if (ref.startsWith("chapter:")) {
      const rest = ref.slice(8);
      return { href: `/books/${rest}`, title: rest.replace("/", " › ") };
    }
    const q = computed.qBySlug.get(ref);
    return { href: `/interview/${ref}`, title: q?.title ?? ref };
  };

  const hovered = hover !== null ? computed.last30[hover] : null;

  return (
    <div className="mx-auto max-w-5xl px-4 py-8 pb-24 sm:px-6 lg:px-8">
      <header className="mb-6 border-b border-dashed border-[var(--border)] pb-5">
        <h1 className="flex items-center gap-3 font-serif text-3xl font-bold tracking-tight text-[var(--ink)]">
          <LayoutDashboard className="h-7 w-7 text-[var(--accent)]" />
          {s.title}
        </h1>
        <p className="mt-1 text-sm text-[var(--ink-muted)]">{s.hi(data.displayName)}</p>
      </header>

      <h2 className="mb-2 font-mono text-[0.6875rem] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
        {s.today}
      </h2>
      <div className="mb-8 grid grid-cols-2 gap-3 md:grid-cols-4">
        <StatTile icon={BookOpenCheck} label={s.postsToday} value={computed.today.posts.size} />
        <StatTile icon={MessagesSquare} label={s.interviewToday} value={computed.today.interview.size} />
        <StatTile icon={Code2} label={s.leetcodeToday} value={computed.today.leetcode.size} />
        <StatTile icon={Flame} label={s.streak} value={computed.streak} sub={s.longest(computed.longest)} />
      </div>

      <section className="paper-card mb-8 rounded-xl p-4">
        <div className="mb-3 flex flex-wrap items-baseline justify-between gap-2">
          <h2 className="font-mono text-[0.6875rem] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
            {s.last30}
          </h2>
          <span className="flex items-center gap-1 text-xs text-[var(--ink-muted)]">
            <CalendarCheck className="h-3.5 w-3.5" />
            {s.activeDays(computed.activeDays30)}
          </span>
        </div>
        <div className="relative">
          <div
            className="flex h-32 items-end gap-[2px] border-b border-[var(--border)]"
            onMouseLeave={() => setHover(null)}
          >
            {computed.last30.map((d, i) => {
              const value = d.posts + d.interview + d.leetcode;
              const h = value ? Math.max(6, (value / computed.max30) * 100) : 0;
              return (
                <div
                  key={d.key}
                  className="flex h-full flex-1 cursor-default items-end"
                  onMouseEnter={() => setHover(i)}
                  onFocus={() => setHover(i)}
                  onBlur={() => setHover(null)}
                  tabIndex={0}
                  aria-label={`${d.label}: ${d.posts} ${s.posts}, ${d.interview} ${s.questions}, ${d.leetcode} ${s.solved}`}
                >
                  <div
                    className={`w-full rounded-t-[4px] transition-opacity ${
                      hover === null || hover === i ? "opacity-100" : "opacity-50"
                    } ${value ? "bg-[var(--accent)]" : ""}`}
                    style={{ height: `${h}%` }}
                  />
                </div>
              );
            })}
          </div>
          <div className="mt-1 flex justify-between font-mono text-[0.625rem] text-[var(--ink-muted)]">
            <span>{computed.last30[0].label}</span>
            <span>{computed.last30[29].label}</span>
          </div>
          {hovered && (
            <div
              className="pointer-events-none absolute -top-2 z-10 -translate-x-1/2 -translate-y-full rounded-lg border border-[var(--border)] bg-[var(--surface)] px-2.5 py-1.5 text-xs shadow-md"
              style={{ left: `${((hover! + 0.5) / 30) * 100}%` }}
            >
              <div className="font-semibold text-[var(--ink)]">{hovered.label}</div>
              {hovered.posts + hovered.interview + hovered.leetcode === 0 ? (
                <div className="text-[var(--ink-muted)]">{s.noActivity}</div>
              ) : (
                <div className="whitespace-nowrap text-[var(--ink-muted)]">
                  {hovered.posts} {s.posts} · {hovered.interview} {s.questions} · {hovered.leetcode} {s.solved}
                </div>
              )}
            </div>
          )}
        </div>
      </section>

      <div className="mb-8 grid gap-6 md:grid-cols-2">
        <section>
          <h2 className="mb-2 font-mono text-[0.6875rem] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
            {s.overall}
          </h2>
          <div className="paper-card space-y-3 rounded-xl p-4 text-sm">
            <div>
              <div className="mb-1 font-semibold text-[var(--ink)]">{s.postsRead}</div>
              <Meter done={data.readPosts} total={data.totalPosts} />
            </div>
            <div>
              <div className="mb-1 flex items-baseline justify-between font-semibold text-[var(--ink)]">
                <span>{s.interviewKnown}</span>
                {computed.reviewCount > 0 && (
                  <span className="text-xs font-normal text-amber-600">{s.toReview(computed.reviewCount)}</span>
                )}
              </div>
              <Meter done={computed.conceptsKnown} total={computed.conceptsTotal} />
            </div>
            <div>
              <div className="mb-1 font-semibold text-[var(--ink)]">{s.leetcodeKnown}</div>
              <Meter done={computed.codingKnown} total={computed.codingTotal} />
            </div>
          </div>

          <h2 className="mb-2 mt-6 font-mono text-[0.6875rem] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
            {s.byTopic}
          </h2>
          <div className="paper-card space-y-2.5 rounded-xl p-4 text-sm">
            {computed.groups.map((g) => (
              <div key={g.slug}>
                <div className="mb-0.5 text-[var(--ink)]">{g.label}</div>
                <Meter done={g.done} total={g.total} />
              </div>
            ))}
          </div>
        </section>

        <section>
          <h2 className="mb-2 font-mono text-[0.6875rem] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
            {s.todayList}
          </h2>
          <div className="paper-card mb-6 rounded-xl p-4 text-sm">
            {computed.todayPosts.length === 0 ? (
              <p className="text-[var(--ink-muted)]">{s.nothingToday}</p>
            ) : (
              <ul className="space-y-1.5">
                {computed.todayPosts.map((ref) => {
                  const l = refLink(ref);
                  return (
                    <li key={ref}>
                      <Link href={l.href} className="font-semibold text-[var(--ink)] hover:text-[var(--accent)]">
                        {l.title}
                      </Link>
                    </li>
                  );
                })}
              </ul>
            )}
          </div>

          <h2 className="mb-2 font-mono text-[0.6875rem] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
            {s.recent}
          </h2>
          <div className="paper-card rounded-xl text-sm">
            {computed.recent.length === 0 ? (
              <p className="p-4 text-[var(--ink-muted)]">{s.empty}</p>
            ) : (
              <ul className="divide-y divide-[var(--border)]">
                {computed.recent.map((e, i) => {
                  const l = refLink(e.ref);
                  return (
                    <li key={`${e.at}-${i}`} className="flex items-start gap-2 px-4 py-2">
                      <span className="mt-0.5 w-24 shrink-0 font-mono text-[0.625rem] text-[var(--ink-muted)]">
                        {new Date(e.at).toLocaleString(locale === "vi" ? "vi-VN" : "en-US", {
                          month: "short",
                          day: "numeric",
                          hour: "2-digit",
                          minute: "2-digit",
                        })}
                      </span>
                      <span className="min-w-0">
                        <span className="text-[var(--ink-muted)]">
                          {s.kinds[e.kind] ?? e.kind}
                          {e.kind === "interview_mark" && e.detail
                            ? ` (${e.detail === "known" ? s.known : s.review})`
                            : ""}
                          {": "}
                        </span>
                        <Link href={l.href} className="text-[var(--ink)] hover:text-[var(--accent)]">
                          {l.title}
                        </Link>
                      </span>
                    </li>
                  );
                })}
              </ul>
            )}
          </div>
        </section>
      </div>
    </div>
  );
}

"use client";

import React, { useEffect, useRef, useState } from "react";
import Link from "next/link";
import {
  Check,
  CheckCircle2,
  Circle,
  Languages,
  Link2,
  LogIn,
  Minus,
  PenSquare,
  Plus,
} from "lucide-react";
import type { ContentLang } from "@/lib/types";
import { useLocale } from "./LocaleProvider";
import { useTheme } from "./ThemeProvider";
import { useAccount } from "./AccountProvider";
import { MarkdownRenderer } from "./markdown/MarkdownRenderer";

interface ArticleReaderControlsProps {
  content: string;
  editHref: string;
  readOnly: boolean;
  postLang?: ContentLang;
  translation?: { slug: string; title: string; lang: ContentLang } | null;
  translateHref?: string;
  progressKey?: string;
  itemType?: "post" | "chapter";
  itemSlug?: string;
  bookSlug?: string;
}

export function ArticleReaderControls({
  content,
  editHref,
  readOnly,
  postLang = "en",
  translation = null,
  translateHref,
  progressKey,
  itemType = "post",
  itemSlug,
  bookSlug,
}: ArticleReaderControlsProps) {
  const { t } = useLocale();
  const { preferences, updatePreferences } = useTheme();
  const { user, getProgress, recordScrollProgress, toggleReadStatus, openAuthModal } =
    useAccount();
  const [copiedLink, setCopiedLink] = useState(false);

  const entry = progressKey ? getProgress(progressKey) : undefined;
  const isCompleted = Boolean(entry?.completed);

  const lastSentPctRef = useRef<number>(entry?.progress ?? 0);
  lastSentPctRef.current = entry?.progress ?? 0;

  const userId = user?.id;

  // Automatically track scroll reading progress for signed-in accounts
  useEffect(() => {
    if (!userId || !progressKey || !itemSlug) return;
    if (entry?.manualStatus === "unread") return;

    let timer: ReturnType<typeof setTimeout> | null = null;

    const computeAndSchedule = () => {
      const docHeight = document.documentElement.scrollHeight;
      const winHeight = window.innerHeight;
      if (docHeight <= 0) return;

      const rawPct = Math.round(((window.scrollY + winHeight * 0.72) / docHeight) * 100);
      const pct = Math.min(100, Math.max(5, rawPct));
      const prev = lastSentPctRef.current;

      const crossedMilestone = pct - prev >= 12 || (pct >= 85 && prev < 85);
      if (!crossedMilestone) return;

      if (timer) clearTimeout(timer);
      timer = setTimeout(() => {
        lastSentPctRef.current = pct;
        void recordScrollProgress({
          key: progressKey,
          type: itemType,
          slug: itemSlug,
          bookSlug,
          progress: pct,
        });
      }, 900);
    };

    const bootTimer = setTimeout(computeAndSchedule, 1400);
    window.addEventListener("scroll", computeAndSchedule, { passive: true });
    return () => {
      clearTimeout(bootTimer);
      if (timer) clearTimeout(timer);
      window.removeEventListener("scroll", computeAndSchedule);
    };
  }, [userId, progressKey, itemType, itemSlug, bookSlug, entry?.manualStatus, recordScrollProgress]);

  const handleCopyUrl = async () => {
    try {
      await navigator.clipboard.writeText(window.location.href);
      setCopiedLink(true);
      setTimeout(() => setCopiedLink(false), 1800);
    } catch {
      // Ignore clipboard failure
    }
  };

  const handleToggleRead = () => {
    if (!progressKey || !itemSlug) return;
    void toggleReadStatus({
      key: progressKey,
      type: itemType,
      slug: itemSlug,
      bookSlug,
    });
  };

  return (
    <div>
      <div className="paper-card mb-8 flex flex-wrap items-center justify-between gap-2.5 rounded-xl px-4 py-2.5">
        <div className="flex flex-wrap items-center gap-2">
          {/* Font Family */}
          <div className="inline-flex rounded-lg border border-[var(--border)] bg-[var(--bg)] p-0.5 text-xs">
            <button
              type="button"
              onClick={() => updatePreferences({ fontFamily: "serif" })}
              className={`rounded-md px-2.5 py-1 font-serif font-medium transition-colors ${
                preferences.fontFamily === "serif"
                  ? "bg-[var(--surface)] text-[var(--ink)] shadow-2xs"
                  : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
              }`}
            >
              Serif
            </button>
            <button
              type="button"
              onClick={() => updatePreferences({ fontFamily: "sans" })}
              className={`rounded-md px-2.5 py-1 font-sans font-medium transition-colors ${
                preferences.fontFamily === "sans"
                  ? "bg-[var(--surface)] text-[var(--ink)] shadow-2xs"
                  : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
              }`}
            >
              Sans
            </button>
          </div>

          {/* Inline Font Size Stepper */}
          <div className="inline-flex items-center rounded-lg border border-[var(--border)] bg-[var(--bg)] text-xs">
            <button
              type="button"
              onClick={() => updatePreferences({ fontSize: preferences.fontSize - 5 })}
              title="Decrease font size"
              aria-label="Decrease font size"
              className="px-2 py-1 text-[var(--ink-muted)] hover:text-[var(--ink)]"
            >
              <Minus className="h-3 w-3" />
            </button>
            <span className="font-mono text-[0.6875rem] font-semibold text-[var(--ink)]">
              {preferences.fontSize}%
            </span>
            <button
              type="button"
              onClick={() => updatePreferences({ fontSize: preferences.fontSize + 5 })}
              title="Increase font size"
              aria-label="Increase font size"
              className="px-2 py-1 text-[var(--ink-muted)] hover:text-[var(--ink)]"
            >
              <Plus className="h-3 w-3" />
            </button>
          </div>

          {/* Translation Switch */}
          {translation ? (
            <Link
              href={`/posts/${translation.slug}`}
              className="inline-flex items-center gap-1.5 rounded-lg border border-[var(--accent)]/40 bg-[var(--accent-soft)] px-2.5 py-1 text-xs font-semibold text-[var(--accent)] transition-colors hover:border-[var(--accent)]"
            >
              <Languages className="h-3.5 w-3.5" />
              <span>
                {translation.lang === "vi"
                  ? t.article.readInVietnamese
                  : t.article.readInEnglish}
              </span>
            </Link>
          ) : !readOnly && translateHref ? (
            <Link
              href={translateHref}
              className="inline-flex items-center gap-1 rounded-lg border border-dashed border-[var(--border)] px-2.5 py-1 text-xs font-medium text-[var(--ink-muted)] hover:border-[var(--accent)] hover:text-[var(--accent)]"
            >
              <Languages className="h-3.5 w-3.5" />
              <span>
                {postLang === "vi" ? t.article.translateToEn : t.article.translateToVi}
              </span>
            </Link>
          ) : null}
        </div>

        <div className="flex flex-wrap items-center gap-2">
          {progressKey && itemSlug && (
            <button
              type="button"
              onClick={handleToggleRead}
              className={`inline-flex items-center gap-1.5 rounded-lg border px-2.5 py-1 text-xs font-semibold transition-colors ${
                isCompleted
                  ? "border-[var(--accent)] bg-[var(--accent-soft)] text-[var(--accent)]"
                  : "border-[var(--border)] bg-[var(--bg)] text-[var(--ink-muted)] hover:border-[var(--accent)] hover:text-[var(--ink)]"
              }`}
            >
              {isCompleted ? (
                <>
                  <CheckCircle2 className="h-3.5 w-3.5" />
                  <span>{t.account.completedBadge}</span>
                </>
              ) : (
                <>
                  <Circle className="h-3.5 w-3.5" />
                  <span>{user ? t.account.markRead : t.account.signIn}</span>
                </>
              )}
            </button>
          )}

          <button
            type="button"
            onClick={handleCopyUrl}
            className="inline-flex items-center gap-1.5 rounded-lg border border-[var(--border)] bg-[var(--bg)] px-2.5 py-1 text-xs font-medium text-[var(--ink-muted)] hover:text-[var(--ink)]"
          >
            {copiedLink ? (
              <>
                <Check className="h-3.5 w-3.5 text-[var(--accent)]" />
                <span>{t.article.linkCopied}</span>
              </>
            ) : (
              <>
                <Link2 className="h-3.5 w-3.5" />
                <span>{t.article.share}</span>
              </>
            )}
          </button>

          {!readOnly && (
            <Link
              href={editHref}
              className="inline-flex items-center gap-1.5 rounded-lg bg-[var(--accent)] px-3 py-1 text-xs font-semibold text-white transition-colors hover:bg-[var(--accent-hover)]"
            >
              <PenSquare className="h-3.5 w-3.5" />
              <span>{t.article.edit}</span>
            </Link>
          )}
        </div>
      </div>

      <MarkdownRenderer
        content={content}
        fontMode={preferences.fontFamily}
        textSize="lg"
      />

      {/* End-of-article Reading Completion Card */}
      {progressKey && itemSlug && (
        <div className="paper-card mt-12 flex flex-wrap items-center justify-between gap-3 rounded-xl px-5 py-4">
          <div className="text-xs">
            {user ? (
              <span className="font-medium text-[var(--ink)]">
                @{user.username} ·{" "}
                {isCompleted
                  ? `${t.account.completedBadge} (${entry?.progress ?? 100}%)`
                  : entry && entry.progress > 0
                    ? `${entry.progress}% ${t.account.inProgress}`
                    : t.account.unread}
              </span>
            ) : (
              <span className="text-[var(--ink-muted)]">{t.account.signInToTrack}</span>
            )}
          </div>

          {user ? (
            <button
              type="button"
              onClick={handleToggleRead}
              className={`inline-flex items-center gap-1.5 rounded-lg px-3.5 py-1.5 text-xs font-semibold transition-colors ${
                isCompleted
                  ? "border border-[var(--border)] bg-[var(--bg)] text-[var(--ink-muted)] hover:border-[var(--accent)] hover:text-[var(--ink)]"
                  : "bg-[var(--accent)] text-white hover:bg-[var(--accent-hover)]"
              }`}
            >
              <CheckCircle2 className="h-3.5 w-3.5" />
              <span>{isCompleted ? t.account.markUnread : t.account.markRead}</span>
            </button>
          ) : (
            <button
              type="button"
              onClick={() => openAuthModal("login")}
              className="inline-flex items-center gap-1.5 rounded-lg bg-[var(--accent)] px-3.5 py-1.5 text-xs font-semibold text-white hover:bg-[var(--accent-hover)]"
            >
              <LogIn className="h-3.5 w-3.5" />
              <span>{t.account.signIn}</span>
            </button>
          )}
        </div>
      )}
    </div>
  );
}

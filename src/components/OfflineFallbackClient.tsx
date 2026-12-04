"use client";

import React from "react";
import Link from "next/link";
import { RefreshCw, WifiOff, BookOpen } from "lucide-react";
import { useLocale } from "./LocaleProvider";

export function OfflineFallbackClient() {
  const { t } = useLocale();

  return (
    <main className="mx-auto flex min-h-[70vh] max-w-lg items-center justify-center px-4 py-16">
      <div className="paper-card w-full rounded-2xl p-8 text-center">
        <div className="mx-auto mb-4 flex h-12 w-12 items-center justify-center rounded-xl bg-[var(--accent-soft)] text-[var(--accent)]">
          <WifiOff className="h-6 w-6" />
        </div>
        <h1 className="font-serif text-2xl font-bold text-[var(--ink)]">
          {t.pwa.offlineTitle}
        </h1>
        <p className="mt-2.5 text-sm leading-relaxed text-[var(--ink-muted)]">
          {t.pwa.offlineDesc}
        </p>

        <div className="mt-6 flex flex-wrap items-center justify-center gap-3">
          <button
            type="button"
            onClick={() => window.location.reload()}
            className="inline-flex items-center gap-2 rounded-lg bg-[var(--accent)] px-4 py-2 text-xs font-semibold text-white hover:bg-[var(--accent-hover)]"
          >
            <RefreshCw className="h-3.5 w-3.5" />
            {t.pwa.retry}
          </button>
          <Link
            href="/"
            className="inline-flex items-center gap-2 rounded-lg border border-[var(--border)] bg-[var(--bg)] px-4 py-2 text-xs font-semibold text-[var(--ink)] hover:border-[var(--accent)]"
          >
            <BookOpen className="h-3.5 w-3.5" />
            {t.pwa.backHome}
          </Link>
        </div>
      </div>
    </main>
  );
}

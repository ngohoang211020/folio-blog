"use client";

import React, { useEffect, useMemo, useRef, useState } from "react";
import Link from "next/link";
import { CheckCircle2, LayoutDashboard, LogIn, LogOut } from "lucide-react";
import { useAccount } from "./AccountProvider";
import { useLocale } from "./LocaleProvider";

export function AccountMenu() {
  const { user, loading, openAuthModal, logout } = useAccount();
  const { t } = useLocale();
  const [open, setOpen] = useState(false);
  const menuRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const onOutside = (e: MouseEvent) => {
      if (menuRef.current && !menuRef.current.contains(e.target as Node)) {
        setOpen(false);
      }
    };
    document.addEventListener("mousedown", onOutside);
    return () => document.removeEventListener("mousedown", onOutside);
  }, []);

  const stats = useMemo(() => {
    if (!user?.progress) return { read: 0, inProgress: 0 };
    const entries = Object.values(user.progress);
    const read = entries.filter((e) => e.completed).length;
    const inProgress = entries.filter((e) => !e.completed && e.progress > 0).length;
    return { read, inProgress };
  }, [user]);

  if (loading) {
    return (
      <div className="inline-flex h-[32px] shrink-0 items-center gap-1.5 whitespace-nowrap rounded-lg border border-[var(--border)] bg-[var(--bg)] px-2.5 text-[0.75rem] font-semibold text-[var(--ink)] opacity-60 pointer-events-none">
        <LogIn className="h-3.5 w-3.5" />
        <span className="hidden sm:inline">{t.account.signIn}</span>
      </div>
    );
  }

  if (!user) {
    return (
      <button
        type="button"
        onClick={() => openAuthModal("login")}
        className="inline-flex h-[32px] shrink-0 items-center gap-1.5 whitespace-nowrap rounded-lg border border-[var(--border)] bg-[var(--bg)] px-2.5 text-[0.75rem] font-semibold text-[var(--ink)] transition-colors hover:border-[var(--accent)] hover:text-[var(--accent)]"
      >
        <LogIn className="h-3.5 w-3.5" />
        <span className="hidden sm:inline">{t.account.signIn}</span>
      </button>
    );
  }

  const initial = (user.displayName || user.username).charAt(0).toUpperCase();

  return (
    <div className="relative shrink-0" ref={menuRef}>
      <button
        type="button"
        onClick={() => setOpen((v) => !v)}
        aria-label={`@${user.username}`}
        className="flex h-[32px] shrink-0 items-center gap-1.5 whitespace-nowrap rounded-lg border border-[var(--border)] bg-[var(--bg)] px-2 text-[0.75rem] font-semibold text-[var(--ink)] transition-colors hover:border-[var(--accent)]"
      >
        <span className="flex h-5 w-5 items-center justify-center rounded-md bg-[var(--accent)] font-serif text-[0.6875rem] font-bold text-white">
          {initial}
        </span>
        <span className="hidden max-w-[90px] truncate lg:inline">
          {user.displayName}
        </span>
      </button>

      {open && (
        <div className="paper-card absolute right-0 top-full z-50 mt-2 w-60 overflow-hidden rounded-xl p-3 text-xs">
          <div className="border-b border-dashed border-[var(--border)] pb-2.5">
            <div className="truncate font-serif text-sm font-bold text-[var(--ink)]">
              {user.displayName}
            </div>
            <div className="truncate font-mono text-[0.6875rem] text-[var(--ink-muted)]">
              @{user.username}
            </div>
          </div>

          <div className="my-2.5 rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-2">
            <div className="text-[0.625rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
              {t.account.readProgressTitle}
            </div>
            <div className="mt-1 flex items-center justify-between font-mono text-xs">
              <span className="inline-flex items-center gap-1 font-semibold text-[var(--ink)]">
                <CheckCircle2 className="h-3.5 w-3.5 text-[var(--accent)]" />
                {stats.read} {t.account.articlesRead}
              </span>
              <span className="text-[var(--ink-muted)]">
                {stats.inProgress} {t.account.inProgress}
              </span>
            </div>
          </div>

          <Link
            href="/dashboard"
            onClick={() => setOpen(false)}
            className="flex w-full items-center gap-2 rounded-lg px-2.5 py-2 text-left font-semibold text-[var(--ink)] hover:bg-[var(--surface-soft)]"
          >
            <LayoutDashboard className="h-3.5 w-3.5 text-[var(--accent)]" />
            <span>{t.account.dashboard}</span>
          </Link>

          <button
            type="button"
            onClick={() => {
              setOpen(false);
              void logout();
            }}
            className="flex w-full items-center gap-2 rounded-lg px-2.5 py-2 text-left font-medium text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-rose-600"
          >
            <LogOut className="h-3.5 w-3.5" />
            <span>{t.account.signOut}</span>
          </button>
        </div>
      )}
    </div>
  );
}

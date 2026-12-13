"use client";

import React, { useEffect, useRef, useState } from "react";
import Link from "next/link";
import { usePathname } from "next/navigation";
import {
  BookOpen,
  ChevronDown,
  FilePlus2,
  PenSquare,
  Search,
  Upload,
} from "lucide-react";
import { useLocale } from "./LocaleProvider";
import { CommandSearch } from "./CommandSearch";
import { AppearanceMenu } from "./AppearanceMenu";
import { AccountMenu } from "./AccountMenu";
import { useAccount } from "./AccountProvider";

export function Navbar({ siteName = "Folio" }: { siteName?: string }) {
  const pathname = usePathname();
  const { t } = useLocale();
  const { user } = useAccount();
  const [searchOpen, setSearchOpen] = useState(false);
  const [writeMenuOpen, setWriteMenuOpen] = useState(false);
  const menuRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === "k") {
        e.preventDefault();
        setSearchOpen((prev) => !prev);
      }
    };
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, []);

  useEffect(() => {
    const onClickOutside = (e: MouseEvent) => {
      if (menuRef.current && !menuRef.current.contains(e.target as Node)) {
        setWriteMenuOpen(false);
      }
    };
    document.addEventListener("mousedown", onClickOutside);
    return () => document.removeEventListener("mousedown", onClickOutside);
  }, []);

  const navItems = [
    { href: "/", key: "feed", label: t.nav.feed, match: (p: string) => p === "/" || p.startsWith("/posts/") },
    { href: "/books", key: "books", label: t.nav.books, match: (p: string) => p.startsWith("/books") },
    { href: "/categories", key: "topics", label: t.nav.topics, match: (p: string) => p.startsWith("/categories") },
    { href: "/library", key: "library", label: t.nav.library, match: (p: string) => p.startsWith("/library") },
    ...(user?.isAdmin
      ? [{ href: "/radar", key: "radar", label: t.nav.radar, match: (p: string) => p.startsWith("/radar") }]
      : []),
    { href: "/interview", key: "interview", label: t.nav.interview, match: (p: string) => p.startsWith("/interview") },
  ];

  return (
    <>
      <header className="sticky top-0 z-40 border-b border-[var(--border)] bg-[var(--surface)]/92 backdrop-blur-sm">
        <div className="mx-auto flex h-[64px] max-w-7xl items-center justify-between gap-2 px-4 sm:px-6 lg:px-8">
          <div className="flex min-w-0 items-center gap-4 lg:gap-6">
            <Link href="/" className="flex shrink-0 items-center gap-2.5 group">
              <span className="flex h-[32px] w-[32px] -rotate-2 items-center justify-center rounded-md border border-black/15 bg-[var(--accent)] font-serif text-[1rem] font-bold text-white shadow-[2px_2px_0_0_var(--shadow-color)] transition-transform group-hover:rotate-0">
                {siteName.charAt(0).toUpperCase()}
              </span>
              <span className="font-serif text-[1.25rem] font-bold tracking-tight text-[var(--ink)]">
                {siteName}
              </span>
            </Link>

            <nav className="hidden items-center gap-0.5 md:flex lg:gap-1">
              {navItems.map((item) => {
                const active = item.match(pathname);
                return (
                  <Link
                    key={item.href}
                    href={item.href}
                    className={`shrink-0 whitespace-nowrap border-b-2 px-2.5 py-1.5 text-[0.875rem] transition-colors ${
                      active
                        ? "border-[var(--accent)] font-semibold text-[var(--ink)]"
                        : "border-transparent text-[var(--ink-muted)] hover:text-[var(--ink)]"
                    }`}
                  >
                    {item.label}
                  </Link>
                );
              })}
            </nav>
          </div>

          <div className="flex shrink-0 items-center gap-1.5 sm:gap-2">
            <button
              type="button"
              onClick={() => setSearchOpen(true)}
              aria-label={t.nav.search}
              className="flex h-[32px] shrink-0 items-center gap-2 whitespace-nowrap rounded-lg border border-[var(--border)] bg-[var(--bg)] px-2.5 text-[0.75rem] text-[var(--ink-muted)] transition-colors hover:border-[var(--accent)] hover:text-[var(--ink)]"
            >
              <Search className="h-3.5 w-3.5" />
              <span className="hidden xl:inline">{t.nav.search}</span>
              <kbd className="hidden rounded border border-[var(--border)] bg-[var(--surface)] px-1.5 py-0.5 font-mono text-[0.625rem] font-medium xl:inline-block">
                ⌘K
              </kbd>
            </button>

            <div className="relative flex shrink-0 items-center" ref={menuRef}>
              <div className="inline-flex h-[32px] shrink-0 overflow-hidden whitespace-nowrap rounded-lg border border-black/15 bg-[var(--accent)] text-white shadow-[2px_2px_0_0_var(--shadow-color)] transition-colors hover:bg-[var(--accent-hover)]">
                <Link
                  href="/write"
                  className="inline-flex items-center gap-1.5 px-2.5 text-[0.75rem] font-semibold"
                >
                  <PenSquare className="h-3.5 w-3.5" />
                  <span className="hidden sm:inline">{t.nav.write}</span>
                </Link>
                <button
                  type="button"
                  onClick={() => setWriteMenuOpen((v) => !v)}
                  aria-label="Create options"
                  className="border-l border-white/25 px-1.5 hover:bg-black/10"
                >
                  <ChevronDown className="h-3.5 w-3.5" />
                </button>
              </div>

              {writeMenuOpen && (
                <div className="paper-card absolute right-0 top-full mt-2 w-60 overflow-hidden rounded-xl py-1.5">
                  <Link
                    href="/write"
                    onClick={() => setWriteMenuOpen(false)}
                    className="flex items-center gap-2.5 px-3.5 py-2 text-sm text-[var(--ink)] hover:bg-[var(--surface-soft)]"
                  >
                    <FilePlus2 className="h-4 w-4 text-[var(--accent)]" />
                    <div>
                      <div className="font-medium">{t.nav.newPost}</div>
                      <div className="text-[0.6875rem] text-[var(--ink-muted)]">
                        {t.nav.newPostDesc}
                      </div>
                    </div>
                  </Link>
                  <Link
                    href="/books?new=1"
                    onClick={() => setWriteMenuOpen(false)}
                    className="flex items-center gap-2.5 px-3.5 py-2 text-sm text-[var(--ink)] hover:bg-[var(--surface-soft)]"
                  >
                    <BookOpen className="h-4 w-4 text-amber-700 dark:text-amber-400" />
                    <div>
                      <div className="font-medium">{t.nav.newBook}</div>
                      <div className="text-[0.6875rem] text-[var(--ink-muted)]">
                        {t.nav.newBookDesc}
                      </div>
                    </div>
                  </Link>
                  <Link
                    href="/library"
                    onClick={() => setWriteMenuOpen(false)}
                    className="flex items-center gap-2.5 px-3.5 py-2 text-sm text-[var(--ink)] hover:bg-[var(--surface-soft)]"
                  >
                    <Upload className="h-4 w-4 text-teal-700 dark:text-teal-400" />
                    <div>
                      <div className="font-medium">{t.nav.uploadMedia}</div>
                      <div className="text-[0.6875rem] text-[var(--ink-muted)]">
                        {t.nav.uploadMediaDesc}
                      </div>
                    </div>
                  </Link>
                </div>
              )}
            </div>

            <AppearanceMenu />
            <AccountMenu />
          </div>
        </div>
      </header>

      <CommandSearch open={searchOpen} onClose={() => setSearchOpen(false)} />
    </>
  );
}

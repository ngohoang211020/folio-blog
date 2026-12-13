"use client";

import React from "react";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { BookOpen, FolderOpen, GraduationCap, Home, PenSquare, Radio } from "lucide-react";
import { useLocale } from "./LocaleProvider";
import { useAccount } from "./AccountProvider";

export function MobileBottomNav() {
  const pathname = usePathname();
  const { t } = useLocale();
  const { user } = useAccount();

  // Keep full-screen reading/writing workspaces unobstructed on mobile
  if (
    pathname.startsWith("/library/read/") ||
    pathname.startsWith("/write") ||
    pathname.startsWith("/edit/") ||
    pathname.startsWith("/interview/new") ||
    pathname.startsWith("/interview/edit/")
  ) {
    return null;
  }

  const tabs = [
    {
      href: "/",
      label: t.nav.feed,
      icon: Home,
      active: pathname === "/" || pathname.startsWith("/posts/"),
    },
    {
      href: "/books",
      label: t.nav.books,
      icon: BookOpen,
      active: pathname.startsWith("/books"),
    },
    ...(user?.isAdmin
      ? [
          {
            href: "/radar",
            label: t.nav.radar,
            icon: Radio,
            active: pathname.startsWith("/radar"),
          },
        ]
      : []),
    {
      href: "/interview",
      label: t.nav.interview,
      icon: GraduationCap,
      active: pathname.startsWith("/interview"),
    },
    {
      href: "/library",
      label: t.nav.library,
      icon: FolderOpen,
      active: pathname.startsWith("/library"),
    },
    {
      href: "/write",
      label: t.nav.write,
      icon: PenSquare,
      active: pathname.startsWith("/write"),
    },
  ];

  return (
    <nav
      aria-label="Mobile navigation"
      className="fixed inset-x-0 bottom-0 z-40 border-t border-[var(--border)] bg-[var(--surface)]/95 backdrop-blur-md md:hidden pb-[env(safe-area-inset-bottom)]"
    >
      <div className={`grid ${tabs.length >= 7 ? "grid-cols-7" : tabs.length === 6 ? "grid-cols-6" : "grid-cols-5"}`}>
        {tabs.map((tab) => {
          const Icon = tab.icon;
          return (
            <Link
              key={tab.href}
              href={tab.href}
              className={`flex flex-col items-center justify-center gap-0.5 py-2 text-[0.625rem] font-semibold transition-colors ${
                tab.active
                  ? "text-[var(--accent)]"
                  : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
              }`}
            >
              <Icon className={`h-4 w-4 ${tab.active ? "stroke-[2.25]" : ""}`} />
              <span className="truncate max-w-[60px]">{tab.label}</span>
            </Link>
          );
        })}
      </div>
    </nav>
  );
}

"use client";

import React, { useEffect, useState } from "react";
import { ListTree } from "lucide-react";
import type { TocHeading } from "@/lib/types";
import { useLocale } from "./LocaleProvider";

export function TableOfContents({ headings }: { headings: TocHeading[] }) {
  const { t } = useLocale();
  const [activeId, setActiveId] = useState<string>(headings[0]?.id ?? "");

  useEffect(() => {
    if (headings.length === 0) return;

    const elements = headings
      .map((h) => document.getElementById(h.id))
      .filter((el): el is HTMLElement => el !== null);

    if (elements.length === 0) return;

    const observer = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (entry.isIntersecting) {
            setActiveId(entry.target.id);
            break;
          }
        }
      },
      {
        rootMargin: "-90px 0px -65% 0px",
        threshold: 0.1,
      }
    );

    elements.forEach((el) => observer.observe(el));
    return () => observer.disconnect();
  }, [headings]);

  if (headings.length === 0) return null;

  return (
    <nav aria-label="Table of contents" className="sticky top-24">
      <div className="mb-3 flex items-center gap-2 text-xs font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
        <ListTree className="h-3.5 w-3.5 text-[var(--accent)]" />
        <span>{t.article.onThisPage}</span>
      </div>
      <ul className="space-y-1.5 border-l border-[var(--border)]">
        {headings.map((h) => {
          const isActive = activeId === h.id;
          const indent = h.level === 3 ? "pl-5" : h.level >= 4 ? "pl-7" : "pl-3";
          return (
            <li key={h.id}>
              <a
                href={`#${h.id}`}
                onClick={() => setActiveId(h.id)}
                className={`-ml-px block border-l-2 py-1 pr-2 text-xs leading-snug transition-colors ${indent} ${
                  isActive
                    ? "border-[var(--accent)] font-semibold text-[var(--accent)]"
                    : "border-transparent text-[var(--ink-muted)] hover:border-[var(--ink-muted)] hover:text-[var(--ink)]"
                }`}
              >
                {h.text}
              </a>
            </li>
          );
        })}
      </ul>
    </nav>
  );
}

"use client";

import { useCallback, useEffect, useState } from "react";
import type { InterviewMark } from "@/lib/types";
import { useAccount } from "../AccountProvider";

/**
 * Known/review marks are stored on the signed-in account (/api/interview/marks),
 * so progress follows the user across devices and feeds the dashboard.
 * Anonymous visitors can browse but marking opens the sign-in dialog.
 *
 * Marks made before this change lived in localStorage; they are imported into
 * the account once, on the first signed-in load, and then cleared.
 */

type Marks = Record<string, InterviewMark>;

const LEGACY_KEY = "folio-interview-marks";
const EVENT = "folio-interview-marks-change";

// One shared copy per page so the sidebar, list and detail views stay in sync.
let cache: { userId: string; marks: Marks } | null = null;
let inflight: Promise<void> | null = null;

function emit() {
  window.dispatchEvent(new Event(EVENT));
}

function readLegacy(): Marks {
  try {
    const raw = localStorage.getItem(LEGACY_KEY);
    const parsed = raw ? JSON.parse(raw) : {};
    return parsed && typeof parsed === "object" ? (parsed as Marks) : {};
  } catch {
    return {};
  }
}

async function load(userId: string): Promise<void> {
  const legacy = readLegacy();
  const hasLegacy = Object.keys(legacy).length > 0;
  const res = await fetch("/api/interview/marks", {
    method: hasLegacy ? "POST" : "GET",
    credentials: "same-origin",
    headers: hasLegacy ? { "Content-Type": "application/json" } : undefined,
    body: hasLegacy ? JSON.stringify({ marks: legacy }) : undefined,
  });
  if (!res.ok) return;
  const data = (await res.json()) as { marks?: Marks };
  cache = { userId, marks: data.marks ?? {} };
  if (hasLegacy) {
    try {
      localStorage.removeItem(LEGACY_KEY);
    } catch {
      // ignore
    }
  }
  emit();
}

export function useInterviewMarks() {
  const { user, openAuthModal } = useAccount();
  const userId = user?.id ?? null;
  const [marks, setMarks] = useState<Marks>(() =>
    cache && cache.userId === userId ? cache.marks : {}
  );

  useEffect(() => {
    const sync = () => setMarks(cache && cache.userId === userId ? cache.marks : {});
    window.addEventListener(EVENT, sync);
    sync();
    if (userId && (!cache || cache.userId !== userId) && !inflight) {
      inflight = load(userId)
        .catch(() => undefined)
        .finally(() => {
          inflight = null;
        });
    }
    return () => window.removeEventListener(EVENT, sync);
  }, [userId]);

  const setMark = useCallback(
    (slug: string, mark: InterviewMark | null) => {
      if (!userId) {
        openAuthModal("login");
        return;
      }
      const prev = cache && cache.userId === userId ? cache.marks : {};
      const next = { ...prev };
      if (mark) next[slug] = mark;
      else delete next[slug];
      cache = { userId, marks: next };
      emit();
      fetch("/api/interview/marks", {
        method: "PUT",
        credentials: "same-origin",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ slug, mark }),
      })
        .then((res) => {
          if (!res.ok) throw new Error(String(res.status));
        })
        .catch(() => {
          // Roll back the optimistic update.
          cache = { userId, marks: prev };
          emit();
        });
    },
    [userId, openAuthModal]
  );

  return { marks, setMark, signedIn: Boolean(userId) };
}

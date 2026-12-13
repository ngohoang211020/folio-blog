"use client";

import { useCallback, useEffect, useState } from "react";
import type { InterviewMark } from "@/lib/types";

const KEY = "folio-interview-marks";
const EVENT = "folio-interview-marks-change";

function read(): Record<string, InterviewMark> {
  try {
    const raw = localStorage.getItem(KEY);
    const parsed = raw ? JSON.parse(raw) : {};
    return parsed && typeof parsed === "object" ? parsed : {};
  } catch {
    return {};
  }
}

/** Per-browser known/review marks, kept in localStorage and synced across components. */
export function useInterviewMarks() {
  const [marks, setMarks] = useState<Record<string, InterviewMark>>({});

  useEffect(() => {
    setMarks(read());
    const sync = () => setMarks(read());
    window.addEventListener(EVENT, sync);
    window.addEventListener("storage", sync);
    return () => {
      window.removeEventListener(EVENT, sync);
      window.removeEventListener("storage", sync);
    };
  }, []);

  const setMark = useCallback((slug: string, mark: InterviewMark | null) => {
    const next = read();
    if (mark) next[slug] = mark;
    else delete next[slug];
    try {
      localStorage.setItem(KEY, JSON.stringify(next));
    } catch {
      // ignore
    }
    setMarks(next);
    window.dispatchEvent(new Event(EVENT));
  }, []);

  return { marks, setMark };
}

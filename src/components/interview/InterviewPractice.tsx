"use client";

import React, { useCallback, useEffect, useMemo, useRef, useState } from "react";
import Link from "next/link";
import { ArrowRight, Eye, EyeOff, Mic, MicOff, Shuffle, X } from "lucide-react";
import type { InterviewMark, InterviewQuestionMeta } from "@/lib/types";
import type { InterviewStrings } from "./interview-i18n";
import { DifficultyBadge, MarkButtons, SpeakButton, TopicBadge } from "./InterviewBits";
import type { SpeechControls } from "./useSpeech";
import { useLocale } from "../LocaleProvider";

// Minimal Web Speech API (recognition) typings — not part of lib.dom.
interface RecognitionResultEvent {
  resultIndex: number;
  results: ArrayLike<{ isFinal: boolean; 0: { transcript: string } }>;
}
interface Recognition {
  lang: string;
  continuous: boolean;
  interimResults: boolean;
  onresult: ((e: RecognitionResultEvent) => void) | null;
  onend: (() => void) | null;
  onerror: (() => void) | null;
  start: () => void;
  stop: () => void;
}
type RecognitionCtor = new () => Recognition;

function getRecognitionCtor(): RecognitionCtor | null {
  if (typeof window === "undefined") return null;
  const w = window as unknown as {
    SpeechRecognition?: RecognitionCtor;
    webkitSpeechRecognition?: RecognitionCtor;
  };
  return w.SpeechRecognition ?? w.webkitSpeechRecognition ?? null;
}

function shuffle<T>(list: T[]): T[] {
  const out = [...list];
  for (let i = out.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [out[i], out[j]] = [out[j], out[i]];
  }
  return out;
}

export function InterviewPractice({
  questions,
  marks,
  setMark,
  speech,
  s,
  onClose,
}: {
  questions: InterviewQuestionMeta[];
  marks: Record<string, InterviewMark>;
  setMark: (slug: string, mark: InterviewMark | null) => void;
  speech: SpeechControls;
  s: InterviewStrings;
  onClose: () => void;
}) {
  const { locale } = useLocale();
  const [skipKnown, setSkipKnown] = useState(true);
  const [autoSpeak, setAutoSpeak] = useState(true);
  const [seed, setSeed] = useState(0);
  const [index, setIndex] = useState(0);
  const [revealed, setRevealed] = useState(false);
  const [transcript, setTranscript] = useState("");
  const [recording, setRecording] = useState(false);
  const recRef = useRef<Recognition | null>(null);
  const recognitionSupported = useMemo(() => Boolean(getRecognitionCtor()), []);

  // Deck is fixed per session (seed); marks changing mid-session must not reshuffle it.
  const deck = useMemo(() => {
    const pool = skipKnown ? questions.filter((q) => marks[q.slug] !== "known") : questions;
    return shuffle(pool);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [questions, skipKnown, seed]);

  const current = deck[index];

  const stopRecording = useCallback(() => {
    recRef.current?.stop();
    recRef.current = null;
    setRecording(false);
  }, []);

  useEffect(() => {
    setRevealed(false);
    setTranscript("");
    stopRecording();
    if (current && autoSpeak && speech.supported) {
      speech.speak(`practice-q-${current.slug}`, current.title);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [current?.slug]);

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") onClose();
    };
    window.addEventListener("keydown", onKey);
    return () => {
      window.removeEventListener("keydown", onKey);
      recRef.current?.stop();
    };
  }, [onClose]);

  const startRecording = () => {
    const Ctor = getRecognitionCtor();
    if (!Ctor) return;
    speech.stop();
    const rec = new Ctor();
    rec.lang = "en-US";
    rec.continuous = true;
    rec.interimResults = true;
    let finalText = transcript ? `${transcript} ` : "";
    rec.onresult = (e) => {
      let interim = "";
      for (let i = e.resultIndex; i < e.results.length; i++) {
        const r = e.results[i];
        if (r.isFinal) finalText += `${r[0].transcript} `;
        else interim += r[0].transcript;
      }
      setTranscript((finalText + interim).trim());
    };
    rec.onend = () => setRecording(false);
    rec.onerror = () => setRecording(false);
    recRef.current = rec;
    rec.start();
    setRecording(true);
  };

  const next = () => {
    speech.stop();
    setIndex((i) => i + 1);
  };

  // Count a practiced card on the dashboard the first time its answer is revealed.
  const loggedRef = useRef<Set<string>>(new Set());
  useEffect(() => {
    if (!revealed || !current || loggedRef.current.has(current.slug)) return;
    loggedRef.current.add(current.slug);
    fetch("/api/activity", {
      method: "POST",
      credentials: "same-origin",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ kind: "interview_practice", ref: current.slug }),
    }).catch(() => undefined);
  }, [revealed, current]);

  const grade = (mark: InterviewMark | null) => {
    if (!current) return;
    setMark(current.slug, mark);
  };

  return (
    <div className="fixed inset-0 z-50 flex items-end justify-center bg-black/40 p-0 backdrop-blur-sm sm:items-center sm:p-6">
      <div className="paper-card flex max-h-[92vh] w-full max-w-2xl flex-col overflow-hidden rounded-t-2xl sm:rounded-2xl">
        <div className="flex items-center justify-between gap-3 border-b border-[var(--border)] px-5 py-3">
          <div>
            <div className="font-serif text-lg font-bold text-[var(--ink)]">{s.practiceTitle}</div>
            <div className="text-[0.6875rem] text-[var(--ink-muted)]">{s.practiceScope}</div>
          </div>
          <div className="flex items-center gap-3 text-xs text-[var(--ink-muted)]">
            <label className="inline-flex items-center gap-1">
              <input
                type="checkbox"
                checked={skipKnown}
                onChange={(e) => {
                  setSkipKnown(e.target.checked);
                  setIndex(0);
                }}
              />
              {s.onlyUnknown}
            </label>
            <label className="inline-flex items-center gap-1">
              <input
                type="checkbox"
                checked={autoSpeak}
                onChange={(e) => setAutoSpeak(e.target.checked)}
              />
              {s.autoSpeak}
            </label>
            <button
              type="button"
              onClick={onClose}
              aria-label={s.close}
              className="rounded-md p-1 hover:bg-[var(--surface-soft)]"
            >
              <X className="h-4 w-4" />
            </button>
          </div>
        </div>

        <div className="flex-1 overflow-y-auto px-5 py-5">
          {!current ? (
            <div className="py-10 text-center">
              <p className="text-sm text-[var(--ink-muted)]">{deck.length ? s.done : s.empty}</p>
              {deck.length > 0 && (
                <button
                  type="button"
                  onClick={() => {
                    setSeed((n) => n + 1);
                    setIndex(0);
                  }}
                  className="mt-4 inline-flex items-center gap-1.5 rounded-lg border border-[var(--border)] px-3 py-1.5 text-sm font-semibold text-[var(--ink)] hover:border-[var(--accent)]"
                >
                  <Shuffle className="h-4 w-4" />
                  {s.practice}
                </button>
              )}
            </div>
          ) : (
            <>
              <p className="mb-3 text-xs text-[var(--ink-muted)]">{s.practiceHint}</p>
              <div className="mb-2 flex flex-wrap items-center gap-1.5">
                <span className="font-mono text-xs text-[var(--ink-muted)]">
                  {index + 1}/{deck.length}
                </span>
                <TopicBadge topic={current.topic} locale={locale} />
                <DifficultyBadge level={current.difficulty} s={s} />
              </div>
              <h2 className="font-serif text-xl font-bold leading-snug text-[var(--ink)] sm:text-2xl">
                {current.title}
              </h2>

              <div className="mt-4 flex flex-wrap gap-2">
                <SpeakButton
                  id={`practice-q-${current.slug}`}
                  text={current.title}
                  label={s.listenQuestion}
                  speech={speech}
                  s={s}
                />
                {recognitionSupported ? (
                  <button
                    type="button"
                    onClick={recording ? stopRecording : startRecording}
                    className={`inline-flex items-center gap-1.5 rounded-lg border px-3 py-1.5 text-xs font-semibold ${
                      recording
                        ? "animate-pulse border-rose-600 bg-rose-600 text-white"
                        : "border-[var(--border)] text-[var(--ink)] hover:border-rose-600"
                    }`}
                  >
                    {recording ? <MicOff className="h-3.5 w-3.5" /> : <Mic className="h-3.5 w-3.5" />}
                    {recording ? s.stopRecording : s.record}
                  </button>
                ) : (
                  <span className="self-center text-[0.6875rem] text-[var(--ink-muted)]">
                    {s.recordUnsupported}
                  </span>
                )}
                <button
                  type="button"
                  onClick={() => setRevealed((v) => !v)}
                  className="inline-flex items-center gap-1.5 rounded-lg border border-[var(--border)] px-3 py-1.5 text-xs font-semibold text-[var(--ink)] hover:border-[var(--accent)]"
                >
                  {revealed ? <EyeOff className="h-3.5 w-3.5" /> : <Eye className="h-3.5 w-3.5" />}
                  {revealed ? s.hide : s.reveal}
                </button>
              </div>

              {transcript && (
                <div className="mt-4 rounded-xl border border-dashed border-[var(--border)] p-3">
                  <div className="mb-1 text-[0.6875rem] font-bold uppercase tracking-wide text-[var(--ink-muted)]">
                    {s.yourAnswer}
                  </div>
                  <p className="text-sm leading-relaxed text-[var(--ink)]">{transcript}</p>
                </div>
              )}

              {revealed && (
                <div className="mt-4 rounded-xl bg-[var(--surface-soft)] p-4">
                  <div className="mb-2 flex items-center justify-between gap-2">
                    <span className="text-[0.6875rem] font-bold uppercase tracking-wide text-[var(--accent)]">
                      {s.spokenAnswer}
                    </span>
                    <SpeakButton
                      id={`practice-a-${current.slug}`}
                      text={current.spokenAnswer}
                      label={s.listenAnswer}
                      speech={speech}
                      s={s}
                    />
                  </div>
                  <p className="whitespace-pre-line text-sm leading-relaxed text-[var(--ink)]">
                    {current.spokenAnswer || "—"}
                  </p>
                  <Link
                    href={`/interview/${current.slug}`}
                    className="mt-3 inline-block text-xs font-semibold text-[var(--accent)] hover:underline"
                  >
                    {s.openDetail} →
                  </Link>
                </div>
              )}
            </>
          )}
        </div>

        {current && (
          <div className="flex flex-wrap items-center justify-between gap-2 border-t border-[var(--border)] px-5 py-3">
            <MarkButtons mark={marks[current.slug]} onChange={grade} s={s} />
            <button
              type="button"
              onClick={next}
              className="inline-flex items-center gap-1.5 rounded-lg border border-black/15 bg-[var(--accent)] px-3.5 py-1.5 text-sm font-semibold text-white hover:bg-[var(--accent-hover)]"
            >
              {s.next}
              <ArrowRight className="h-4 w-4" />
            </button>
          </div>
        )}
      </div>
    </div>
  );
}

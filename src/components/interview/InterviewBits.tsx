"use client";

import React from "react";
import { BookmarkCheck, RotateCcw, Square, Volume2, X } from "lucide-react";
import { getInterviewTopic } from "@/lib/interview-topics";
import type { InterviewDifficulty, InterviewMark, InterviewTopic } from "@/lib/types";
import type { InterviewStrings } from "./interview-i18n";
import { isNaturalVoice, type SpeechControls } from "./useSpeech";

const DIFF_STYLES: Record<InterviewDifficulty, string> = {
  easy: "border-emerald-300 text-emerald-700 dark:border-emerald-800 dark:text-emerald-300",
  medium: "border-amber-300 text-amber-700 dark:border-amber-800 dark:text-amber-300",
  hard: "border-rose-300 text-rose-700 dark:border-rose-800 dark:text-rose-300",
};

export function DifficultyBadge({ level, s }: { level: InterviewDifficulty; s: InterviewStrings }) {
  return (
    <span
      className={`rounded border px-1.5 py-0.5 font-mono text-[0.625rem] font-bold uppercase ${DIFF_STYLES[level]}`}
    >
      {s[level]}
    </span>
  );
}

export function TopicBadge({ topic, locale }: { topic: InterviewTopic; locale: "en" | "vi" }) {
  const info = getInterviewTopic(topic);
  return (
    <span className="inline-flex items-center gap-1.5 rounded-lg border border-[var(--border)] bg-[var(--surface)] px-2 py-0.5 text-[0.6875rem] font-semibold text-[var(--ink)]">
      <span className="h-2 w-2 rounded-full" style={{ backgroundColor: info?.color ?? "#999" }} />
      {info?.label[locale] ?? topic}
    </span>
  );
}

export function MarkBadge({ mark, s }: { mark?: InterviewMark; s: InterviewStrings }) {
  if (!mark) return null;
  return mark === "known" ? (
    <span className="rounded bg-emerald-100 px-1.5 py-0.5 text-[0.625rem] font-bold uppercase text-emerald-800 dark:bg-emerald-950 dark:text-emerald-300">
      {s.known}
    </span>
  ) : (
    <span className="rounded bg-amber-100 px-1.5 py-0.5 text-[0.625rem] font-bold uppercase text-amber-800 dark:bg-amber-950 dark:text-amber-300">
      {s.review}
    </span>
  );
}

export function MarkButtons({
  mark,
  onChange,
  s,
}: {
  mark?: InterviewMark;
  onChange: (mark: InterviewMark | null) => void;
  s: InterviewStrings;
}) {
  const base =
    "inline-flex items-center gap-1.5 rounded-lg border px-3 py-1.5 text-xs font-semibold transition-colors";
  return (
    <div className="flex flex-wrap items-center gap-2">
      <button
        type="button"
        onClick={() => onChange(mark === "known" ? null : "known")}
        className={`${base} ${
          mark === "known"
            ? "border-emerald-600 bg-emerald-600 text-white"
            : "border-[var(--border)] text-[var(--ink)] hover:border-emerald-600"
        }`}
      >
        <BookmarkCheck className="h-3.5 w-3.5" />
        {s.markKnown}
      </button>
      <button
        type="button"
        onClick={() => onChange(mark === "review" ? null : "review")}
        className={`${base} ${
          mark === "review"
            ? "border-amber-500 bg-amber-500 text-white"
            : "border-[var(--border)] text-[var(--ink)] hover:border-amber-500"
        }`}
      >
        <RotateCcw className="h-3.5 w-3.5" />
        {s.markReview}
      </button>
      {mark && (
        <button
          type="button"
          onClick={() => onChange(null)}
          className={`${base} border-transparent text-[var(--ink-muted)] hover:text-[var(--ink)]`}
        >
          <X className="h-3.5 w-3.5" />
          {s.clearMark}
        </button>
      )}
    </div>
  );
}

export function SpeakButton({
  id,
  text,
  label,
  speech,
  s,
  variant = "outline",
}: {
  id: string;
  text: string;
  label: string;
  speech: SpeechControls;
  s: InterviewStrings;
  variant?: "outline" | "solid";
}) {
  if (!speech.supported) return null;
  const active = speech.speakingId === id;
  const cls =
    variant === "solid"
      ? "border-black/15 bg-[var(--accent)] text-white shadow-[2px_2px_0_0_var(--shadow-color)] hover:bg-[var(--accent-hover)]"
      : "border-[var(--border)] bg-[var(--surface)] text-[var(--ink)] hover:border-[var(--accent)]";
  return (
    <button
      type="button"
      onClick={() => (active ? speech.stop() : speech.speak(id, text))}
      className={`inline-flex items-center gap-1.5 rounded-lg border px-3 py-1.5 text-xs font-semibold transition-colors ${cls}`}
      aria-pressed={active}
    >
      {active ? <Square className="h-3.5 w-3.5" /> : <Volume2 className="h-3.5 w-3.5" />}
      {active ? s.stop : label}
    </button>
  );
}

export function SpeechSettings({ speech, s }: { speech: SpeechControls; s: InterviewStrings }) {
  const [showHelp, setShowHelp] = React.useState(false);
  if (!speech.supported) {
    return <p className="text-xs text-[var(--ink-muted)]">{s.speechUnsupported}</p>;
  }
  const best = speech.voices[0];
  return (
    <div className="text-xs text-[var(--ink-muted)]">
      <div className="flex flex-wrap items-center gap-2">
        <label className="inline-flex items-center gap-1.5">
          {s.speed}
          <select
            value={speech.rate}
            onChange={(e) => speech.setRate(Number(e.target.value))}
            className="rounded-md border border-[var(--border)] bg-[var(--bg)] px-1.5 py-1 text-[var(--ink)]"
          >
            {[0.75, 0.9, 1, 1.1, 1.25, 1.5].map((r) => (
              <option key={r} value={r}>
                {r}×
              </option>
            ))}
          </select>
        </label>
        {speech.voices.length > 0 && (
          <label className="inline-flex min-w-0 items-center gap-1.5">
            {s.voice}
            <select
              value={speech.voiceUri}
              onChange={(e) => speech.setVoiceUri(e.target.value)}
              className="max-w-[220px] truncate rounded-md border border-[var(--border)] bg-[var(--bg)] px-1.5 py-1 text-[var(--ink)]"
            >
              <option value="">
                {s.voiceAuto}
                {best ? ` (${best.name})` : ""}
              </option>
              {speech.voices.map((v) => (
                <option key={v.voiceURI} value={v.voiceURI}>
                  {isNaturalVoice(v) ? "★ " : ""}
                  {v.name} ({v.lang})
                </option>
              ))}
            </select>
          </label>
        )}
        <button
          type="button"
          onClick={() =>
            speech.speakingId === "voice-test"
              ? speech.stop()
              : speech.speak("voice-test", s.voiceSample)
          }
          className="inline-flex items-center gap-1 rounded-md border border-[var(--border)] px-2 py-1 text-[var(--ink)] hover:border-[var(--accent)]"
        >
          <Volume2 className="h-3 w-3" />
          {s.testVoice}
        </button>
        <button
          type="button"
          onClick={() => setShowHelp((v) => !v)}
          className={`rounded-md px-1.5 py-1 font-semibold ${
            speech.hasNaturalVoice ? "text-[var(--ink-muted)]" : "text-[var(--accent)]"
          } hover:underline`}
        >
          {speech.hasNaturalVoice ? s.voiceHelpShort : s.voiceRobotic}
        </button>
      </div>
      {showHelp && (
        <div className="mt-2 max-w-xl rounded-lg border border-dashed border-[var(--border)] bg-[var(--surface)] p-3 leading-relaxed text-[var(--ink)]">
          <p className="mb-1.5 font-semibold">{s.voiceHelpTitle}</p>
          <ul className="list-disc space-y-1 pl-4">
            <li>{s.voiceHelpMac}</li>
            <li>{s.voiceHelpEdge}</li>
            <li>{s.voiceHelpChrome}</li>
            <li>{s.voiceHelpIos}</li>
          </ul>
          <p className="mt-1.5 text-[var(--ink-muted)]">{s.voiceHelpStar}</p>
        </div>
      )}
    </div>
  );
}

"use client";

import React, { useCallback, useEffect, useMemo, useRef, useState } from "react";
import Link from "next/link";
import {
  AlertTriangle,
  ArrowLeft,
  BookOpen,
  CheckCircle2,
  ChevronRight,
  Clock,
  ExternalLink,
  EyeOff,
  Lightbulb,
  Loader2,
  Play,
  RotateCcw,
  Square,
  Volume2,
  XCircle,
} from "lucide-react";
import type { InterviewQuestion, InterviewQuestionMeta } from "@/lib/types";
import {
  buildSources,
  cleanCompileLog,
  parseCompileErrors,
  parseResults,
  type CaseResult,
  type CaseStatus,
} from "@/lib/leetcode-playground/harness";
import type { PlaygroundSpec } from "@/lib/leetcode-playground/types";
import { MarkdownRenderer } from "../../markdown/MarkdownRenderer";
import { useLocale } from "../../LocaleProvider";
import { DifficultyBadge, SpeechSettings } from "../InterviewBits";
import { interviewStrings } from "../interview-i18n";
import { InterviewShell } from "../InterviewShell";
import { useInterviewMarks } from "../useInterviewMarks";
import { useSpeech } from "../useSpeech";
import { compileAndRun, initJava, JAVA_VERSION, type JavaPhase } from "./cheerpj";
import { JavaEditor, type JavaEditorRef } from "./JavaEditor";
import { playgroundStrings, type PlaygroundStrings } from "./playground-i18n";

type Tab = "problem" | "walkthrough" | "hints" | "solution";

type RunState =
  | { kind: "idle" }
  | { kind: "busy"; phase: JavaPhase; startedAt: number }
  | { kind: "compileError"; log: string; harnessError: boolean }
  | { kind: "done"; results: CaseResult[]; finished: boolean; output: string }
  | { kind: "crash"; message: string };

const codeKey = (slug: string) => `folio-lc-code:${slug}`;

/** The "## Problem" section of the write-up (without the approach/solution). */
function problemSection(content: string): string {
  const m = /^##\s+Problem\s*\n([\s\S]*?)(?=^##\s|^```)/m.exec(content);
  if (m) return m[1].trim();
  const cut = content.search(/^(##\s|```)/m);
  return (cut > 0 ? content.slice(0, cut) : content).trim();
}

function statusLabel(status: CaseStatus, p: PlaygroundStrings): string {
  switch (status) {
    case "pass":
      return p.statusPass;
    case "fail":
      return p.statusFail;
    case "error":
      return p.statusError;
    case "timeout":
      return p.statusTimeout;
    case "skipped":
      return p.statusSkipped;
    default:
      return p.statusBadspec;
  }
}

function StatusIcon({ status }: { status: CaseStatus }) {
  if (status === "pass") return <CheckCircle2 className="h-4 w-4 text-emerald-600" />;
  if (status === "timeout") return <Clock className="h-4 w-4 text-amber-600" />;
  if (status === "skipped") return <EyeOff className="h-4 w-4 text-[var(--ink-muted)]" />;
  return <XCircle className="h-4 w-4 text-rose-600" />;
}

function Mono({ label, value, tone }: { label: string; value: string; tone?: "bad" | "good" }) {
  const color =
    tone === "bad"
      ? "text-rose-700 dark:text-rose-300"
      : tone === "good"
        ? "text-emerald-700 dark:text-emerald-300"
        : "text-[var(--ink)]";
  return (
    <div className="min-w-0">
      <div className="mb-0.5 font-mono text-[10px] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
        {label}
      </div>
      <pre
        className={`max-h-40 overflow-auto whitespace-pre-wrap break-all rounded-md border border-[var(--border)] bg-[var(--surface-soft)] px-2 py-1.5 font-mono text-[12px] ${color}`}
      >
        {value}
      </pre>
    </div>
  );
}

export function PlaygroundClient({
  question,
  spec,
  questions,
  draftCount,
}: {
  question: InterviewQuestion;
  spec: PlaygroundSpec;
  questions: InterviewQuestionMeta[];
  draftCount?: number;
}) {
  const { locale } = useLocale();
  const s = interviewStrings(locale);
  const p = playgroundStrings(locale);
  const speech = useSpeech();
  const { marks, setMark } = useInterviewMarks();
  const editorRef = useRef<JavaEditorRef>(null);
  const [tab, setTab] = useState<Tab>("problem");
  const [run, setRun] = useState<RunState>({ kind: "idle" });
  const [openCase, setOpenCase] = useState<number | null>(null);
  const [hintsShown, setHintsShown] = useState(0);
  const [solutionShown, setSolutionShown] = useState(false);
  const [stepPlaying, setStepPlaying] = useState<number | null>(null);
  const [playAll, setPlayAll] = useState(false);
  const [slow, setSlow] = useState(false);
  const [justSolved, setJustSolved] = useState(false);

  // initial code: saved draft or the starter (read once on mount to avoid hydration mismatch)
  const [initialCode, setInitialCode] = useState<string | null>(null);
  useEffect(() => {
    let saved: string | null = null;
    try {
      saved = localStorage.getItem(codeKey(spec.slug));
    } catch {
      // storage unavailable
    }
    setInitialCode(saved ?? spec.starter);
  }, [spec.slug, spec.starter]);

  const saveTimer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const onCodeChange = useCallback(
    (value: string) => {
      if (saveTimer.current) clearTimeout(saveTimer.current);
      saveTimer.current = setTimeout(() => {
        try {
          if (value === spec.starter) localStorage.removeItem(codeKey(spec.slug));
          else localStorage.setItem(codeKey(spec.slug), value);
        } catch {
          // ignore
        }
      }, 400);
    },
    [spec.slug, spec.starter]
  );

  const busy = run.kind === "busy";

  useEffect(() => {
    if (run.kind !== "busy") {
      setSlow(false);
      return;
    }
    const t = setTimeout(() => setSlow(true), 45000);
    return () => clearTimeout(t);
  }, [run]);

  const warmUp = useCallback(() => {
    initJava().catch(() => undefined);
  }, []);

  const onRun = useCallback(async () => {
    if (run.kind === "busy") return;
    const code = editorRef.current?.getValue() ?? "";
    editorRef.current?.markErrorLines([]);
    setRun({ kind: "busy", phase: "loading", startedAt: Date.now() });
    setJustSolved(false);
    try {
      const out = await compileAndRun(buildSources(spec, code), (phase) =>
        setRun({ kind: "busy", phase, startedAt: Date.now() })
      );
      if (!out.compiled) {
        const errs = parseCompileErrors(out.compileLog);
        const userFile = `${spec.className}.java`;
        editorRef.current?.markErrorLines(errs.filter((e) => e.file === userFile).map((e) => e.line));
        const harnessError = errs.length > 0 && errs.every((e) => e.file === "Main.java");
        setRun({ kind: "compileError", log: cleanCompileLog(out.compileLog) || "javac failed", harnessError });
        return;
      }
      const { results, done } = parseResults(out.output);
      setRun({ kind: "done", results, finished: done, output: out.output });
      const firstBad = results.find((r) => r.status !== "pass");
      setOpenCase(firstBad ? firstBad.i : null);
      if (done && results.length === spec.cases.length && !firstBad) {
        if (marks[spec.slug] !== "known") {
          setMark(spec.slug, "known");
          setJustSolved(true);
        }
      }
    } catch (err) {
      setRun({ kind: "crash", message: err instanceof Error ? err.message : String(err) });
    }
  }, [run.kind, spec, marks, setMark]);

  // ---- walkthrough read-aloud ----
  const steps = spec.walkthrough;
  const playStep = useCallback(
    (i: number, chain: boolean) => {
      if (i >= steps.length) {
        setStepPlaying(null);
        setPlayAll(false);
        return;
      }
      setStepPlaying(i);
      speech.speak(`step-${i}`, `${steps[i].title}. ${steps[i].say}`, () => {
        if (chain) playStep(i + 1, true);
        else setStepPlaying(null);
      });
    },
    [speech, steps]
  );
  const stopSpeech = useCallback(() => {
    speech.stop();
    setStepPlaying(null);
    setPlayAll(false);
  }, [speech]);
  useEffect(() => {
    if (!speech.speakingId) {
      setStepPlaying((cur) => (cur !== null && !playAll ? null : cur));
    }
  }, [speech.speakingId, playAll]);

  const problemMd = useMemo(() => problemSection(question.content), [question.content]);

  const summary = run.kind === "done" ? run.results : [];
  const passCount = summary.filter((r) => r.status === "pass").length;

  const tabs: { id: Tab; label: string }[] = [
    { id: "problem", label: p.tabProblem },
    { id: "walkthrough", label: p.tabWalkthrough },
    { id: "hints", label: p.tabHints },
    { id: "solution", label: p.tabSolution },
  ];

  return (
    <InterviewShell
      draftCount={draftCount}
      questions={questions}
      active={{ section: "leetcode" }}
      activeLabel={s.navLeetcode}
    >
      <div className="mb-4 flex flex-wrap items-center justify-between gap-2 text-xs text-[var(--ink-muted)]">
        <Link href="/interview/leetcode" className="inline-flex items-center gap-1 hover:text-[var(--ink)]">
          <ArrowLeft className="h-3.5 w-3.5" />
          {s.navLeetcode}
        </Link>
        <div className="flex items-center gap-3">
          <Link
            href={`/interview/${question.slug}`}
            className="inline-flex items-center gap-1 hover:text-[var(--ink)]"
          >
            <BookOpen className="h-3.5 w-3.5" />
            {p.fullWriteup}
          </Link>
          {question.leetcodeUrl && (
            <a
              href={question.leetcodeUrl}
              target="_blank"
              rel="noreferrer"
              className="inline-flex items-center gap-1 hover:text-[var(--accent)]"
            >
              <ExternalLink className="h-3.5 w-3.5" />
              {s.leetcode}
            </a>
          )}
        </div>
      </div>

      <header className="mb-4">
        <div className="mb-2 flex flex-wrap items-center gap-1.5">
          <span className="rounded border border-[var(--accent)] px-1.5 py-0.5 font-mono text-[10px] font-bold uppercase text-[var(--accent)]">
            {p.playground}
          </span>
          <DifficultyBadge level={question.difficulty} s={s} />
          {question.tags.map((t) => (
            <span key={t} className="text-[11px] text-[var(--ink-muted)]">
              #{t}
            </span>
          ))}
          {marks[question.slug] === "known" && <CheckCircle2 className="h-4 w-4 text-emerald-600" />}
        </div>
        <h1 className="font-serif text-2xl font-bold leading-tight tracking-tight text-[var(--ink)] sm:text-3xl">
          {question.title}
        </h1>
      </header>

      <div className="playground-grid">
        {/* ---------- left: problem / walkthrough / hints / solution ---------- */}
        <section className="paper-card flex min-w-0 flex-col overflow-hidden rounded-xl">
          <div className="flex gap-1 overflow-x-auto border-b border-[var(--border)] bg-[var(--surface-soft)] px-2 pt-2">
            {tabs.map((t) => (
              <button
                key={t.id}
                type="button"
                onClick={() => setTab(t.id)}
                className={`whitespace-nowrap rounded-t-lg px-3 py-1.5 text-xs font-semibold ${
                  tab === t.id
                    ? "border border-b-0 border-[var(--border)] bg-[var(--surface)] text-[var(--ink)]"
                    : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                }`}
              >
                {t.label}
              </button>
            ))}
          </div>
          <div className="playground-pane overflow-y-auto p-4">
            {tab === "problem" && (
              <div>
                <MarkdownRenderer content={problemMd} textSize="base" />
                {question.complexity && (
                  <p className="mt-4 font-mono text-[11px] text-[var(--ink-muted)]">
                    {s.complexity}: {question.complexity}
                  </p>
                )}
                <div className="mt-5 space-y-2">
                  {spec.cases
                    .filter((c) => !c.hidden)
                    .slice(0, 3)
                    .map((c, i) => (
                      <Mono key={i} label={`${p.caseLabel} ${i + 1}`} value={c.input} />
                    ))}
                </div>
              </div>
            )}

            {tab === "walkthrough" && (
              <div>
                <p className="mb-3 text-sm text-[var(--ink-muted)]">{p.walkthroughIntro}</p>
                <div className="mb-3 flex flex-wrap items-center gap-2">
                  {speech.supported && (
                    <button
                      type="button"
                      onClick={() => {
                        if (playAll || stepPlaying !== null) stopSpeech();
                        else {
                          setPlayAll(true);
                          playStep(0, true);
                        }
                      }}
                      className="inline-flex items-center gap-1.5 rounded-lg border border-black/15 bg-[var(--accent)] px-3 py-1.5 text-xs font-semibold text-white shadow-[2px_2px_0_0_var(--shadow-color)] hover:bg-[var(--accent-hover)]"
                    >
                      {playAll || stepPlaying !== null ? (
                        <Square className="h-3.5 w-3.5" />
                      ) : (
                        <Volume2 className="h-3.5 w-3.5" />
                      )}
                      {playAll || stepPlaying !== null ? p.stopAll : p.playAll}
                    </button>
                  )}
                </div>
                <div className="mb-4">
                  <SpeechSettings speech={speech} s={s} />
                </div>
                <ol className="space-y-3">
                  {steps.map((st, i) => {
                    const active = stepPlaying === i;
                    return (
                      <li
                        key={i}
                        className={`rounded-xl border p-3 transition-colors ${
                          active
                            ? "border-[var(--accent)] bg-[color-mix(in_srgb,var(--accent)_7%,transparent)]"
                            : "border-[var(--border)]"
                        }`}
                      >
                        <div className="mb-1 flex items-center justify-between gap-2">
                          <div className="flex items-center gap-2">
                            <span className="flex h-5 w-5 shrink-0 items-center justify-center rounded-full bg-[var(--surface-soft)] font-mono text-[10px] font-bold text-[var(--ink-muted)]">
                              {i + 1}
                            </span>
                            <span className="text-sm font-bold text-[var(--ink)]">{st.title}</span>
                          </div>
                          {speech.supported && (
                            <button
                              type="button"
                              title={p.playStep}
                              onClick={() => {
                                if (active) stopSpeech();
                                else {
                                  setPlayAll(false);
                                  playStep(i, false);
                                }
                              }}
                              className="rounded-md border border-[var(--border)] p-1 text-[var(--ink-muted)] hover:border-[var(--accent)] hover:text-[var(--ink)]"
                            >
                              {active ? <Square className="h-3.5 w-3.5" /> : <Volume2 className="h-3.5 w-3.5" />}
                            </button>
                          )}
                        </div>
                        <p className="text-[14px] leading-relaxed text-[var(--ink)]">{st.say}</p>
                        {st.noteVi && (
                          <p className="mt-1.5 text-[12.5px] italic leading-relaxed text-[var(--ink-muted)]">
                            🇻🇳 {st.noteVi}
                          </p>
                        )}
                        {st.code && (
                          <pre className="mt-2 overflow-x-auto rounded-md border border-[var(--border)] bg-[var(--surface-soft)] p-2 font-mono text-[12px] text-[var(--ink)]">
                            {st.code}
                          </pre>
                        )}
                      </li>
                    );
                  })}
                </ol>
              </div>
            )}

            {tab === "hints" && (
              <div className="space-y-3">
                {(spec.hints ?? []).slice(0, hintsShown).map((h, i) => (
                  <div
                    key={i}
                    className="flex gap-2 rounded-xl border border-amber-400/50 bg-amber-50/50 p-3 text-sm text-[var(--ink)] dark:bg-amber-500/10"
                  >
                    <Lightbulb className="mt-0.5 h-4 w-4 shrink-0 text-amber-500" />
                    {h}
                  </div>
                ))}
                {hintsShown < (spec.hints?.length ?? 0) ? (
                  <button
                    type="button"
                    onClick={() => setHintsShown((n) => n + 1)}
                    className="inline-flex items-center gap-1 rounded-lg border border-[var(--border)] px-3 py-1.5 text-xs font-semibold text-[var(--ink)] hover:border-[var(--accent)]"
                  >
                    <ChevronRight className="h-3.5 w-3.5" />
                    {p.showHint} ({hintsShown + 1}/{spec.hints?.length ?? 0})
                  </button>
                ) : (
                  <p className="text-xs text-[var(--ink-muted)]">{p.hintsDone}</p>
                )}
              </div>
            )}

            {tab === "solution" && (
              <div>
                <p className="mb-3 text-sm text-[var(--ink-muted)]">{p.solutionNote}</p>
                {solutionShown ? (
                  <>
                    <pre className="overflow-x-auto rounded-lg border border-[var(--border)] bg-[var(--surface-soft)] p-3 font-mono text-[12.5px] leading-relaxed text-[var(--ink)]">
                      {spec.solution}
                    </pre>
                    <button
                      type="button"
                      onClick={() => {
                        if (window.confirm(p.loadSolutionConfirm)) editorRef.current?.setValue(spec.solution);
                      }}
                      className="mt-3 inline-flex items-center gap-1 rounded-lg border border-[var(--border)] px-3 py-1.5 text-xs font-semibold text-[var(--ink)] hover:border-[var(--accent)]"
                    >
                      {p.loadSolution}
                    </button>
                  </>
                ) : (
                  <button
                    type="button"
                    onClick={() => setSolutionShown(true)}
                    className="inline-flex items-center gap-1 rounded-lg border border-[var(--border)] px-3 py-1.5 text-xs font-semibold text-[var(--ink)] hover:border-[var(--accent)]"
                  >
                    {p.revealSolution}
                  </button>
                )}
              </div>
            )}
          </div>
        </section>

        {/* ---------- right: editor + results ---------- */}
        <section className="flex min-w-0 flex-col gap-3">
          <div className="paper-card flex flex-col overflow-hidden rounded-xl">
            <div className="flex flex-wrap items-center justify-between gap-2 border-b border-[var(--border)] bg-[var(--surface-soft)] px-3 py-2">
              <span className="font-mono text-[11px] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
                {spec.className}.java · Java {JAVA_VERSION}
              </span>
              <div className="flex items-center gap-2">
                <button
                  type="button"
                  onClick={() => {
                    if (window.confirm(p.resetConfirm)) editorRef.current?.setValue(spec.starter);
                  }}
                  className="inline-flex items-center gap-1 rounded-md border border-[var(--border)] px-2 py-1 text-xs text-[var(--ink-muted)] hover:text-[var(--ink)]"
                >
                  <RotateCcw className="h-3.5 w-3.5" />
                  {p.reset}
                </button>
                <button
                  type="button"
                  onClick={onRun}
                  disabled={busy || initialCode === null}
                  title={p.shortcut}
                  className="inline-flex items-center gap-1.5 rounded-lg border border-black/15 bg-emerald-600 px-3 py-1.5 text-xs font-semibold text-white shadow-[2px_2px_0_0_var(--shadow-color)] hover:bg-emerald-700 disabled:opacity-60"
                >
                  {busy ? <Loader2 className="h-3.5 w-3.5 animate-spin" /> : <Play className="h-3.5 w-3.5" />}
                  {busy ? p.running : p.run}
                </button>
              </div>
            </div>
            <div className="playground-editor">
              {initialCode !== null && (
                <JavaEditor
                  ref={editorRef}
                  initialValue={initialCode}
                  onChange={onCodeChange}
                  onRun={onRun}
                  onFocus={warmUp}
                />
              )}
            </div>
            <p className="border-t border-[var(--border)] px-3 py-1.5 text-[11px] text-[var(--ink-muted)]">
              {p.javaNote} · {p.shortcut}
            </p>
          </div>

          <div className="paper-card rounded-xl p-3">
            <div className="mb-2 flex items-center justify-between gap-2">
              <h2 className="text-[11px] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
                {p.results}
              </h2>
              {run.kind === "done" && (
                <span
                  className={`text-xs font-bold ${
                    passCount === spec.cases.length ? "text-emerald-600" : "text-rose-600"
                  }`}
                >
                  {passCount === spec.cases.length
                    ? `✓ ${p.allPassed} (${passCount}/${spec.cases.length})`
                    : `${passCount}/${spec.cases.length} ${p.passed}`}
                </span>
              )}
            </div>

            {run.kind === "idle" && (
              <p className="text-xs leading-relaxed text-[var(--ink-muted)]">
                {p.noRunYet} {p.firstRunNote}
              </p>
            )}

            {run.kind === "busy" && (
              <div className="text-xs text-[var(--ink-muted)]">
                <div className="flex items-center gap-2">
                  <Loader2 className="h-4 w-4 animate-spin text-[var(--accent)]" />
                  {run.phase === "loading"
                    ? p.phaseLoading
                    : run.phase === "compiling"
                      ? p.phaseCompiling
                      : p.phaseRunning}
                </div>
                {slow && (
                  <div className="mt-2 flex items-center gap-2 text-amber-700 dark:text-amber-300">
                    <AlertTriangle className="h-4 w-4" />
                    {p.stillRunning}
                    <button
                      type="button"
                      onClick={() => window.location.reload()}
                      className="rounded-md border border-[var(--border)] px-2 py-0.5 font-semibold"
                    >
                      {p.reload}
                    </button>
                  </div>
                )}
              </div>
            )}

            {run.kind === "crash" && (
              <div className="rounded-lg border border-rose-400/60 bg-rose-50/60 p-3 text-xs text-rose-800 dark:bg-rose-500/10 dark:text-rose-200">
                <strong>{p.runtimeError}:</strong> {run.message}
              </div>
            )}

            {run.kind === "compileError" && (
              <div>
                <div className="mb-1 flex items-center gap-1.5 text-sm font-bold text-rose-600">
                  <XCircle className="h-4 w-4" />
                  {p.compileError}
                </div>
                {run.harnessError && <p className="mb-2 text-xs text-[var(--ink)]">{p.signatureError}</p>}
                <pre className="max-h-64 overflow-auto whitespace-pre-wrap rounded-md border border-[var(--border)] bg-[var(--surface-soft)] p-2 font-mono text-[12px] text-rose-700 dark:text-rose-300">
                  {run.log}
                </pre>
                <p className="mt-2 text-[11px] text-[var(--ink-muted)]">{p.javaNote}</p>
              </div>
            )}

            {run.kind === "done" && (
              <div>
                {justSolved && (
                  <p className="mb-2 rounded-lg bg-emerald-50 px-3 py-2 text-xs font-semibold text-emerald-800 dark:bg-emerald-500/10 dark:text-emerald-200">
                    🎉 {p.solvedSaved}
                  </p>
                )}
                <div className="mb-2 flex flex-wrap gap-1.5">
                  {spec.cases.map((c, i) => {
                    const r = run.results.find((x) => x.i === i);
                    const st: CaseStatus = r?.status ?? "skipped";
                    return (
                      <button
                        key={i}
                        type="button"
                        onClick={() => setOpenCase(openCase === i ? null : i)}
                        className={`inline-flex items-center gap-1 rounded-md border px-2 py-1 text-xs font-semibold ${
                          openCase === i ? "border-[var(--accent)]" : "border-[var(--border)]"
                        } ${st === "pass" ? "text-emerald-700 dark:text-emerald-300" : st === "skipped" ? "text-[var(--ink-muted)]" : "text-rose-700 dark:text-rose-300"}`}
                      >
                        <StatusIcon status={st} />
                        {c.hidden ? `${p.hiddenCase} ${i + 1}` : `${p.caseLabel} ${i + 1}`}
                      </button>
                    );
                  })}
                </div>
                {openCase !== null &&
                  (() => {
                    const c = spec.cases[openCase];
                    const r = run.results.find((x) => x.i === openCase);
                    if (!c) return null;
                    const st: CaseStatus = r?.status ?? "skipped";
                    const revealHidden = !c.hidden || st !== "pass";
                    return (
                      <div className="space-y-2 rounded-lg border border-[var(--border)] p-3">
                        <div className="flex items-center gap-1.5 text-sm font-bold text-[var(--ink)]">
                          <StatusIcon status={st} />
                          {statusLabel(st, p)}
                          {r?.ms !== undefined && st !== "skipped" && (
                            <span className="ml-1 font-mono text-[11px] font-normal text-[var(--ink-muted)]">
                              {r.ms.toFixed(1)} ms
                            </span>
                          )}
                        </div>
                        {revealHidden && <Mono label={p.input} value={c.input} />}
                        {r?.actual !== undefined && revealHidden && (
                          <Mono label={p.output} value={r.actual} tone={st === "pass" ? "good" : "bad"} />
                        )}
                        {r?.expected !== undefined && revealHidden && (
                          <Mono label={p.expected} value={r.expected} />
                        )}
                        {r?.error && <Mono label={p.error} value={r.error} tone="bad" />}
                        {r?.stdout && <Mono label={p.stdout} value={r.stdout} />}
                      </div>
                    );
                  })()}
                {!run.finished && run.results.length < spec.cases.length && (
                  <pre className="mt-2 max-h-48 overflow-auto whitespace-pre-wrap rounded-md border border-[var(--border)] bg-[var(--surface-soft)] p-2 font-mono text-[12px] text-rose-700 dark:text-rose-300">
                    {run.output.replace(/@@FOLIO@@.*\n?/g, "") || "Program ended early."}
                  </pre>
                )}
              </div>
            )}
          </div>
          <p className="text-right text-[10px] text-[var(--ink-muted)]">
            <a href="https://cheerpj.com" target="_blank" rel="noreferrer" className="hover:underline">
              {p.poweredBy}
            </a>
          </p>
        </section>
      </div>
    </InterviewShell>
  );
}

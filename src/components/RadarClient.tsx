"use client";

import React, { useState } from "react";
import Link from "next/link";
import {
  CheckCircle2,
  Clock,
  ExternalLink,
  Plus,
  Radio,
  RefreshCw,
  Rss,
  Smartphone,
  Terminal,
  Trash2,
} from "lucide-react";
import type { Category, RadarConfig, RadarRunLog } from "@/lib/types";
import { useLocale } from "./LocaleProvider";

interface RadarClientProps {
  initialConfig: RadarConfig;
  categories: Category[];
  readOnly: boolean;
}

function formatDateTime(iso: string | undefined, locale: "en" | "vi", fallback: string): string {
  if (!iso) return fallback;
  try {
    return new Date(iso).toLocaleString(locale === "vi" ? "vi-VN" : "en-US", {
      month: "short",
      day: "numeric",
      hour: "2-digit",
      minute: "2-digit",
    });
  } catch {
    return fallback;
  }
}

export function RadarClient({ initialConfig, categories, readOnly }: RadarClientProps) {
  const { locale, t } = useLocale();
  const [config, setConfig] = useState<RadarConfig>(initialConfig);
  const [running, setRunning] = useState(false);
  const [saving, setSaving] = useState(false);
  const [banner, setBanner] = useState<{ kind: "ok" | "err"; text: string } | null>(null);
  const [lastRunResult, setLastRunResult] = useState<RadarRunLog | null>(
    initialConfig.history[0] ?? null
  );

  const [newName, setNewName] = useState("");
  const [newUrl, setNewUrl] = useState("");
  const [newCat, setNewCat] = useState(categories[0]?.slug ?? "backend");
  const [addingSource, setAddingSource] = useState(false);
  const [showCronHelp, setShowCronHelp] = useState(false);

  const savePatch = async (
    patch: Partial<
      Pick<
        RadarConfig,
        "enabled" | "intervalMinutes" | "autoPublish" | "maxPostsPerRun" | "topics" | "sources"
      >
    >
  ) => {
    if (readOnly) return;
    setSaving(true);
    setBanner(null);
    try {
      const res = await fetch("/api/radar", {
        method: "PUT",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(patch),
      });
      const data = (await res.json()) as { config?: RadarConfig; error?: string };
      if (!res.ok || !data.config) {
        throw new Error(data.error || "Failed to update settings");
      }
      setConfig(data.config);
    } catch (err) {
      setBanner({
        kind: "err",
        text: err instanceof Error ? err.message : "Failed to save settings",
      });
    } finally {
      setSaving(false);
    }
  };

  const handleRunNow = async () => {
    setRunning(true);
    setBanner(null);
    try {
      const res = await fetch("/api/radar/run", { method: "POST" });
      const data = (await res.json()) as {
        config?: RadarConfig;
        run?: RadarRunLog;
        error?: string;
      };
      if (!res.ok || !data.config || !data.run) {
        throw new Error(data.error || "Radar fetch failed");
      }
      setConfig(data.config);
      setLastRunResult(data.run);
      setBanner({
        kind: "ok",
        text: `${data.run.addedCount} ${t.radar.addedLabel} · ${data.run.skippedCount} ${t.radar.skippedLabel} (${data.run.fetchedCount} checked)`,
      });
    } catch (err) {
      setBanner({
        kind: "err",
        text: err instanceof Error ? err.message : "Fetch failed",
      });
    } finally {
      setRunning(false);
    }
  };

  const toggleTopic = (slug: string) => {
    const nextTopics = config.topics.includes(slug)
      ? config.topics.filter((x) => x !== slug)
      : [...config.topics, slug];
    setConfig((prev) => ({ ...prev, topics: nextTopics }));
    void savePatch({ topics: nextTopics });
  };

  const toggleSource = (id: string) => {
    const nextSources = config.sources.map((s) =>
      s.id === id ? { ...s, enabled: !s.enabled } : s
    );
    setConfig((prev) => ({ ...prev, sources: nextSources }));
    void savePatch({ sources: nextSources });
  };

  const handleAddSource = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!newName.trim() || !newUrl.trim()) return;
    setAddingSource(true);
    setBanner(null);
    try {
      const res = await fetch("/api/radar/sources", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          name: newName.trim(),
          url: newUrl.trim(),
          defaultCategory: newCat,
        }),
      });
      const data = (await res.json()) as { config?: RadarConfig; error?: string };
      if (!res.ok || !data.config) {
        throw new Error(data.error || "Failed to add source");
      }
      setConfig(data.config);
      setNewName("");
      setNewUrl("");
    } catch (err) {
      setBanner({
        kind: "err",
        text: err instanceof Error ? err.message : "Failed to add source",
      });
    } finally {
      setAddingSource(false);
    }
  };

  const handleRemoveSource = async (id: string) => {
    try {
      const res = await fetch(`/api/radar/sources?id=${encodeURIComponent(id)}`, {
        method: "DELETE",
      });
      const data = (await res.json()) as { config?: RadarConfig };
      if (res.ok && data.config) {
        setConfig(data.config);
      }
    } catch {
      // Ignore
    }
  };

  const categoryMap = new Map(categories.map((c) => [c.slug, c]));

  return (
    <main className="mx-auto max-w-7xl px-4 py-10 sm:px-6 lg:px-8">
      {/* Header */}
      <div className="mb-8 flex flex-wrap items-end justify-between gap-4 border-b border-dashed border-[var(--border)] pb-6">
        <div>
          <span className="font-mono text-xs font-semibold uppercase tracking-widest text-[var(--accent)]">
            {t.radar.eyebrow}
          </span>
          <h1 className="mt-1 font-serif text-3xl font-bold text-[var(--ink)] sm:text-4xl">
            {t.radar.title}
          </h1>
          <p className="mt-2 max-w-2xl text-sm text-[var(--ink-muted)]">
            {t.radar.subtitle}
          </p>
        </div>

        <button
          type="button"
          onClick={handleRunNow}
          disabled={running || readOnly}
          className="inline-flex items-center gap-2 rounded-lg border border-black/15 bg-[var(--accent)] px-4 py-2.5 text-xs font-semibold text-white shadow-[2px_2px_0_0_var(--shadow-color)] transition-colors hover:bg-[var(--accent-hover)] disabled:opacity-50"
        >
          <RefreshCw className={`h-4 w-4 ${running ? "animate-spin" : ""}`} />
          <span>{running ? t.radar.fetching : t.radar.fetchNow}</span>
        </button>
      </div>

      {banner && (
        <div
          className={`mb-6 flex items-center gap-2 rounded-xl border px-4 py-3 text-xs font-medium ${
            banner.kind === "ok"
              ? "border-[var(--accent)]/40 bg-[var(--accent-soft)] text-[var(--ink)]"
              : "border-rose-300 bg-rose-50 text-rose-800 dark:border-rose-900 dark:bg-rose-950/50 dark:text-rose-200"
          }`}
        >
          <CheckCircle2 className="h-4 w-4 shrink-0 text-[var(--accent)]" />
          <span>{banner.text}</span>
        </div>
      )}

      <div className="grid grid-cols-1 gap-8 lg:grid-cols-12">
        {/* Left column: Scheduler + Topics */}
        <div className="space-y-6 lg:col-span-5">
          {/* Scheduler Card */}
          <section className="paper-card rounded-2xl p-5">
            <div className="mb-4 flex items-center justify-between">
              <div className="flex items-center gap-2">
                <Radio className="h-4 w-4 text-[var(--accent)]" />
                <h2 className="font-serif text-lg font-bold text-[var(--ink)]">
                  {t.radar.schedulerTitle}
                </h2>
              </div>
              {saving && (
                <span className="font-mono text-[0.6875rem] text-[var(--accent)]">Saving…</span>
              )}
            </div>

            <div className="space-y-4 text-xs">
              <label className="flex cursor-pointer items-center justify-between rounded-xl border border-[var(--border)] bg-[var(--bg)] px-3.5 py-2.5">
                <span className="font-semibold text-[var(--ink)]">{t.radar.enabledLabel}</span>
                <input
                  type="checkbox"
                  checked={config.enabled}
                  disabled={readOnly}
                  onChange={(e) => {
                    const enabled = e.target.checked;
                    setConfig((p) => ({ ...p, enabled }));
                    void savePatch({ enabled });
                  }}
                  className="h-4 w-4 accent-[var(--accent)]"
                />
              </label>

              <div>
                <label className="block text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                  {t.radar.intervalLabel}
                </label>
                <select
                  value={config.intervalMinutes}
                  disabled={readOnly}
                  onChange={(e) => {
                    const intervalMinutes = Number(e.target.value);
                    setConfig((p) => ({ ...p, intervalMinutes }));
                    void savePatch({ intervalMinutes });
                  }}
                  className="mt-1 w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-2 text-xs font-medium text-[var(--ink)] focus:border-[var(--accent)] focus:outline-none"
                >
                  <option value={60}>Every 1 hour</option>
                  <option value={180}>Every 3 hours</option>
                  <option value={360}>Every 6 hours</option>
                  <option value={720}>Every 12 hours</option>
                  <option value={1440}>Daily (24 hours)</option>
                </select>
              </div>

              <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                <div>
                  <label className="block text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                    {t.radar.publishModeLabel}
                  </label>
                  <select
                    value={config.autoPublish ? "published" : "draft"}
                    disabled={readOnly}
                    onChange={(e) => {
                      const autoPublish = e.target.value === "published";
                      setConfig((p) => ({ ...p, autoPublish }));
                      void savePatch({ autoPublish });
                    }}
                    className="mt-1 w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-2 text-xs font-medium text-[var(--ink)] focus:border-[var(--accent)] focus:outline-none"
                  >
                    <option value="published">{t.radar.publishDirect}</option>
                    <option value="draft">{t.radar.saveAsDraft}</option>
                  </select>
                </div>

                <div>
                  <label className="block text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                    {t.radar.maxPerRunLabel}
                  </label>
                  <select
                    value={config.maxPostsPerRun}
                    disabled={readOnly}
                    onChange={(e) => {
                      const maxPostsPerRun = Number(e.target.value);
                      setConfig((p) => ({ ...p, maxPostsPerRun }));
                      void savePatch({ maxPostsPerRun });
                    }}
                    className="mt-1 w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-2 text-xs font-medium text-[var(--ink)] focus:border-[var(--accent)] focus:outline-none"
                  >
                    <option value={3}>3 articles</option>
                    <option value={5}>5 articles</option>
                    <option value={8}>8 articles</option>
                    <option value={12}>12 articles</option>
                  </select>
                </div>
              </div>

              <div className="grid grid-cols-2 gap-3 rounded-xl border border-dashed border-[var(--border)] bg-[var(--bg)] p-3 text-[0.6875rem]">
                <div>
                  <div className="text-[var(--ink-muted)]">{t.radar.lastRun}</div>
                  <div className="mt-0.5 flex items-center gap-1 font-mono font-semibold text-[var(--ink)]">
                    <Clock className="h-3 w-3 text-[var(--accent)]" />
                    {formatDateTime(config.lastRunAt, locale, t.radar.neverRun)}
                  </div>
                </div>
                <div>
                  <div className="text-[var(--ink-muted)]">{t.radar.nextRun}</div>
                  <div className="mt-0.5 font-mono font-semibold text-[var(--ink)]">
                    {config.enabled
                      ? formatDateTime(config.nextRunAt, locale, "Scheduled")
                      : "Paused"}
                  </div>
                </div>
              </div>
            </div>
          </section>

          {/* Subscribed Topics */}
          <section className="paper-card rounded-2xl p-5">
            <h2 className="mb-3 font-serif text-lg font-bold text-[var(--ink)]">
              {t.radar.topicsTitle}
            </h2>
            <div className="flex flex-wrap gap-2">
              {categories.map((cat) => {
                const active = config.topics.includes(cat.slug);
                return (
                  <button
                    key={cat.slug}
                    type="button"
                    disabled={readOnly}
                    onClick={() => toggleTopic(cat.slug)}
                    className={`inline-flex items-center gap-1.5 rounded-lg border px-2.5 py-1.5 text-xs font-medium transition-colors ${
                      active
                        ? "border-[var(--accent)] bg-[var(--accent-soft)] font-semibold text-[var(--ink)]"
                        : "border-[var(--border)] bg-[var(--bg)] text-[var(--ink-muted)] hover:text-[var(--ink)]"
                    }`}
                  >
                    <span
                      className="h-2 w-2 rounded-full"
                      style={{ backgroundColor: cat.color }}
                    />
                    <span>{cat.name}</span>
                  </button>
                );
              })}
            </div>
          </section>

          {/* Mobile PWA & External Cron Guide */}
          <section className="paper-card rounded-2xl p-5">
            <button
              type="button"
              onClick={() => setShowCronHelp((v) => !v)}
              className="flex w-full items-center justify-between text-left"
            >
              <span className="inline-flex items-center gap-2 font-serif text-sm font-bold text-[var(--ink)]">
                <Smartphone className="h-4 w-4 text-[var(--accent)]" />
                {t.radar.mobileCronTitle}
              </span>
              <span className="font-mono text-xs text-[var(--accent)]">
                {showCronHelp ? "−" : "+"}
              </span>
            </button>
            {showCronHelp && (
              <div className="mt-3 space-y-2.5 border-t border-dashed border-[var(--border)] pt-3 text-xs text-[var(--ink-muted)]">
                <p>
                  <strong className="text-[var(--ink)]">Mobile App (PWA):</strong> Open Folio on iPhone Safari (Share → Add to Home Screen) or Android Chrome (Install App). Offline pages &amp; Feed work automatically.
                </p>
                <p className="inline-flex items-center gap-1 font-semibold text-[var(--ink)]">
                  <Terminal className="h-3.5 w-3.5 text-[var(--accent)]" />
                  Optional crontab sync (even when UI isn&apos;t open):
                </p>
                <pre className="overflow-x-auto rounded-lg border border-[var(--border)] bg-[var(--bg)] p-2.5 font-mono text-[0.6875rem] text-[var(--ink)]">
                  {`0 */6 * * * cd "${process.env.NEXT_PUBLIC_APP_DIR || "~/Desktop/Blog "}" && npm run radar:fetch`}
                </pre>
              </div>
            )}
          </section>
        </div>

        {/* Right column: Sources + Run History */}
        <div className="space-y-6 lg:col-span-7">
          {/* Curated Sources */}
          <section className="paper-card rounded-2xl p-5">
            <div className="mb-4 flex items-center justify-between">
              <div className="flex items-center gap-2">
                <Rss className="h-4 w-4 text-[var(--accent)]" />
                <h2 className="font-serif text-lg font-bold text-[var(--ink)]">
                  {t.radar.sourcesTitle} ({config.sources.filter((s) => s.enabled).length}/
                  {config.sources.length})
                </h2>
              </div>
            </div>

            {!readOnly && (
              <form
                onSubmit={handleAddSource}
                className="mb-4 grid grid-cols-1 gap-2 rounded-xl border border-dashed border-[var(--border)] bg-[var(--bg)] p-3 sm:grid-cols-12"
              >
                <input
                  type="text"
                  value={newName}
                  onChange={(e) => setNewName(e.target.value)}
                  placeholder={t.radar.sourceNamePlaceholder}
                  required
                  className="rounded-lg border border-[var(--border)] bg-[var(--surface)] px-3 py-1.5 text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:outline-none sm:col-span-4"
                />
                <input
                  type="url"
                  value={newUrl}
                  onChange={(e) => setNewUrl(e.target.value)}
                  placeholder={t.radar.sourceUrlPlaceholder}
                  required
                  className="rounded-lg border border-[var(--border)] bg-[var(--surface)] px-3 py-1.5 text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:outline-none sm:col-span-4"
                />
                <select
                  value={newCat}
                  onChange={(e) => setNewCat(e.target.value)}
                  className="rounded-lg border border-[var(--border)] bg-[var(--surface)] px-2.5 py-1.5 text-xs text-[var(--ink)] sm:col-span-2"
                >
                  {categories.map((c) => (
                    <option key={c.slug} value={c.slug}>
                      {c.name}
                    </option>
                  ))}
                </select>
                <button
                  type="submit"
                  disabled={addingSource}
                  className="inline-flex items-center justify-center gap-1 rounded-lg bg-[var(--accent)] px-3 py-1.5 text-xs font-semibold text-white hover:bg-[var(--accent-hover)] disabled:opacity-50 sm:col-span-2"
                >
                  <Plus className="h-3.5 w-3.5" />
                  <span>{t.radar.addSourceBtn}</span>
                </button>
              </form>
            )}

            <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2">
              {config.sources.map((src) => {
                const cat = categoryMap.get(src.defaultCategory);
                return (
                  <div
                    key={src.id}
                    className="flex items-start justify-between gap-2 rounded-xl border border-[var(--border)] bg-[var(--bg)] p-3"
                  >
                    <div className="min-w-0 flex-1">
                      <div className="flex items-center gap-2">
                        <span className="truncate text-xs font-bold text-[var(--ink)]">
                          {src.name}
                        </span>
                        <span className="rounded border border-[var(--border)] bg-[var(--surface)] px-1.5 py-0.5 font-mono text-[0.625rem] uppercase text-[var(--ink-muted)]">
                          {src.type}
                        </span>
                      </div>
                      <div className="mt-1 flex items-center gap-1.5 text-[0.6875rem] text-[var(--ink-muted)]">
                        <span
                          className="h-2 w-2 rounded-full"
                          style={{ backgroundColor: cat?.color ?? "#C85A32" }}
                        />
                        <span>{cat?.name ?? src.defaultCategory}</span>
                      </div>
                    </div>

                    <div className="flex items-center gap-2">
                      {src.custom && !readOnly && (
                        <button
                          type="button"
                          onClick={() => void handleRemoveSource(src.id)}
                          aria-label={`Delete ${src.name}`}
                          className="rounded p-1 text-[var(--ink-muted)] hover:text-rose-600"
                        >
                          <Trash2 className="h-3.5 w-3.5" />
                        </button>
                      )}
                      <input
                        type="checkbox"
                        checked={src.enabled}
                        disabled={readOnly}
                        onChange={() => toggleSource(src.id)}
                        aria-label={`Toggle ${src.name}`}
                        className="h-4 w-4 accent-[var(--accent)]"
                      />
                    </div>
                  </div>
                );
              })}
            </div>
          </section>

          {/* Recent Run History & Added Articles */}
          <section className="paper-card rounded-2xl p-5">
            <h2 className="mb-4 font-serif text-lg font-bold text-[var(--ink)]">
              {t.radar.historyTitle}
            </h2>

            {config.history.length === 0 && !lastRunResult ? (
              <p className="rounded-xl border border-dashed border-[var(--border)] bg-[var(--bg)] p-6 text-center text-xs text-[var(--ink-muted)]">
                {t.radar.noRunsYet}
              </p>
            ) : (
              <div className="space-y-3">
                {config.history.slice(0, 6).map((run) => (
                  <div
                    key={run.id}
                    className="rounded-xl border border-[var(--border)] bg-[var(--bg)] p-3.5 text-xs"
                  >
                    <div className="flex flex-wrap items-center justify-between gap-2">
                      <div className="flex items-center gap-2">
                        <span className="rounded bg-[var(--accent-soft)] px-2 py-0.5 font-mono text-[0.625rem] font-bold uppercase text-[var(--accent)]">
                          {run.trigger}
                        </span>
                        <span className="font-mono text-[0.6875rem] text-[var(--ink-muted)]">
                          {formatDateTime(run.finishedAt, locale, "")}
                        </span>
                      </div>
                      <div className="font-mono text-[0.6875rem] font-semibold text-[var(--ink)]">
                        +{run.addedCount} {t.radar.addedLabel} · {run.skippedCount}{" "}
                        {t.radar.skippedLabel}
                      </div>
                    </div>

                    {run.addedSlugs.length > 0 && (
                      <div className="mt-2.5 flex flex-wrap gap-1.5">
                        {run.addedSlugs.map((slug) => (
                          <Link
                            key={slug}
                            href={`/posts/${slug}`}
                            className="inline-flex items-center gap-1 rounded-md border border-[var(--border)] bg-[var(--surface)] px-2.5 py-1 text-[0.6875rem] font-medium text-[var(--ink)] hover:border-[var(--accent)] hover:text-[var(--accent)]"
                          >
                            <span>{slug}</span>
                            <ExternalLink className="h-3 w-3" />
                          </Link>
                        ))}
                      </div>
                    )}

                    {run.errors.length > 0 && (
                      <p className="mt-2 text-[0.6875rem] text-amber-700 dark:text-amber-400">
                        Warnings: {run.errors.slice(0, 2).join(" | ")}
                      </p>
                    )}
                  </div>
                ))}
              </div>
            )}
          </section>
        </div>
      </div>
    </main>
  );
}

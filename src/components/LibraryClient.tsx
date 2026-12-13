"use client";

import React, { useEffect, useMemo, useRef, useState } from "react";
import Link from "next/link";
import {
  BookOpen,
  Check,
  Copy,
  Eye,
  FileText,
  Film,
  Image as ImageIcon,
  Pencil,
  Trash2,
  UploadCloud,
  X,
} from "lucide-react";
import type { Category, MediaItem, MediaType } from "@/lib/types";
import { useLocale } from "./LocaleProvider";

interface LibraryClientProps {
  initialItems: MediaItem[];
  categories: Category[];
  readOnly: boolean;
}

function formatBytes(bytes: number): string {
  if (bytes < 1024) return `${bytes} B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
  return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
}

export function LibraryClient({
  initialItems,
  categories,
  readOnly,
}: LibraryClientProps) {
  const { t } = useLocale();
  const fileInputRef = useRef<HTMLInputElement>(null);
  const [items, setItems] = useState<MediaItem[]>(initialItems);
  const [tab, setTab] = useState<"all" | MediaType>("all");
  const [uploading, setUploading] = useState(false);
  const [uploadError, setUploadError] = useState<string | null>(null);
  const [dragActive, setDragActive] = useState(false);
  const [docTitle, setDocTitle] = useState("");
  const [docCategory, setDocCategory] = useState(categories[0]?.slug ?? "system-design");
  const [copiedPath, setCopiedPath] = useState<string | null>(null);
  const [previewItem, setPreviewItem] = useState<MediaItem | null>(null);
  const [editingPath, setEditingPath] = useState<string | null>(null);
  const [editTitle, setEditTitle] = useState("");
  const [editCategory, setEditCategory] = useState("");
  const [savingEdit, setSavingEdit] = useState(false);
  const [pdfProgress, setPdfProgress] = useState<
    Record<string, { page: number; totalPages: number }>
  >({});

  useEffect(() => {
    const map: Record<string, { page: number; totalPages: number }> = {};
    for (const item of items) {
      if (item.type !== "pdf") continue;
      try {
        const raw = localStorage.getItem(`folio-pdf-progress:${item.filename}`);
        if (raw) {
          const parsed = JSON.parse(raw) as { page?: number; totalPages?: number };
          if (parsed.page && parsed.totalPages) {
            map[item.filename] = {
              page: parsed.page,
              totalPages: parsed.totalPages,
            };
          }
        }
      } catch {
        // Ignore storage errors
      }
    }
    setPdfProgress(map);
  }, [items]);

  const filtered = useMemo(() => {
    if (tab === "all") return items;
    return items.filter((item) => item.type === tab);
  }, [items, tab]);

  const counts = useMemo(
    () => ({
      all: items.length,
      pdf: items.filter((i) => i.type === "pdf").length,
      video: items.filter((i) => i.type === "video").length,
      image: items.filter((i) => i.type === "image").length,
    }),
    [items]
  );

  const handleUploadFiles = async (files: FileList | null) => {
    if (!files || files.length === 0 || readOnly) return;
    setUploading(true);
    setUploadError(null);

    try {
      const uploaded: MediaItem[] = [];
      for (const file of Array.from(files)) {
        const fd = new FormData();
        fd.append("file", file);
        if (docTitle.trim()) fd.append("title", docTitle.trim());
        if (docCategory) fd.append("category", docCategory);

        const res = await fetch("/api/upload", { method: "POST", body: fd });
        const data = (await res.json()) as MediaItem & { error?: string };
        if (!res.ok) {
          throw new Error(data.error || `Failed to upload ${file.name}`);
        }
        uploaded.push(data);
      }

      setItems((prev) => [...uploaded, ...prev]);
      setDocTitle("");
    } catch (err) {
      setUploadError(err instanceof Error ? err.message : "Upload failed.");
    } finally {
      setUploading(false);
      if (fileInputRef.current) fileInputRef.current.value = "";
    }
  };

  const handleCopySnippet = async (item: MediaItem) => {
    try {
      await navigator.clipboard.writeText(item.markdownSnippet);
      setCopiedPath(item.relPath);
      setTimeout(() => setCopiedPath(null), 1800);
    } catch {
      // Ignore clipboard failure
    }
  };

  const startEditing = (item: MediaItem) => {
    setEditingPath(item.relPath);
    setEditTitle(item.title || item.filename.replace(/\.[^.]+$/, ""));
    setEditCategory(item.category || categories[0]?.slug || "system-design");
  };

  const handleSaveEdit = async (item: MediaItem) => {
    const trimmed = editTitle.trim();
    if (!trimmed) return;
    setSavingEdit(true);
    try {
      const res = await fetch(`/api/media/${item.relPath}`, {
        method: "PATCH",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          title: trimmed,
          category: editCategory || undefined,
        }),
      });
      if (res.ok) {
        const updated = (await res.json()) as MediaItem;
        setItems((prev) =>
          prev.map((i) => (i.relPath === item.relPath ? { ...i, ...updated } : i))
        );
        setEditingPath(null);
      }
    } finally {
      setSavingEdit(false);
    }
  };

  const handleDelete = async (item: MediaItem) => {
    if (!window.confirm(`Delete "${item.title || item.filename}" from media storage?`)) {
      return;
    }
    const res = await fetch(`/api/media/${item.relPath}`, { method: "DELETE" });
    if (res.ok) {
      setItems((prev) => prev.filter((i) => i.relPath !== item.relPath));
      if (previewItem?.relPath === item.relPath) setPreviewItem(null);
    }
  };

  return (
    <main className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8">
      <div className="mb-8 border-b border-dashed border-[var(--border)] pb-6">
        <span className="font-hand text-base text-[var(--accent)]">
          {t.library.eyebrow}
        </span>
        <h1 className="mt-0.5 font-serif text-3xl font-bold tracking-tight text-[var(--ink)] sm:text-4xl">
          {t.library.title}
        </h1>
        <p className="mt-1.5 max-w-2xl text-sm text-[var(--ink-muted)]">
          {t.library.subtitle}
        </p>
      </div>

      {/* Upload Dropzone */}
      {!readOnly && (
        <section className="paper-card mb-8 rounded-xl p-5">
          <div className="mb-4 grid grid-cols-1 gap-3 sm:grid-cols-2">
            <input
              type="text"
              value={docTitle}
              onChange={(e) => setDocTitle(e.target.value)}
              placeholder="Optional title (e.g., Designing Data-Intensive Applications Notes)"
              className="rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3.5 py-2 text-xs text-[var(--ink)] placeholder-[var(--ink-muted)] focus:border-[var(--accent)] focus:bg-[var(--surface)] focus:outline-none"
            />
            <select
              value={docCategory}
              onChange={(e) => setDocCategory(e.target.value)}
              className="rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3.5 py-2 text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:bg-[var(--surface)] focus:outline-none"
            >
              {categories.map((c) => (
                <option key={c.slug} value={c.slug}>
                  Category: {c.name}
                </option>
              ))}
            </select>
          </div>

          <div
            onDragOver={(e) => {
              e.preventDefault();
              setDragActive(true);
            }}
            onDragLeave={() => setDragActive(false)}
            onDrop={(e) => {
              e.preventDefault();
              setDragActive(false);
              void handleUploadFiles(e.dataTransfer.files);
            }}
            onClick={() => fileInputRef.current?.click()}
            className={`flex cursor-pointer flex-col items-center justify-center rounded-xl border-2 border-dashed px-6 py-8 text-center transition-colors ${
              dragActive
                ? "border-emerald-500 bg-emerald-50/70 dark:bg-emerald-950/30"
                : "border-zinc-300 bg-zinc-50/70 hover:border-emerald-400 dark:border-zinc-700 dark:bg-zinc-900/50"
            }`}
          >
            <UploadCloud className="h-8 w-8 text-emerald-600 dark:text-emerald-400" />
            <p className="mt-2 text-sm font-medium text-zinc-800 dark:text-zinc-200">
              {uploading
                ? "Uploading to content/media/…"
                : "Drag & drop images, videos (.mp4/.webm/.mov), or PDF books here"}
            </p>
            <p className="mt-1 text-xs text-zinc-500 dark:text-zinc-400">
              Or click to browse files from your computer
            </p>
            <input
              ref={fileInputRef}
              type="file"
              multiple
              accept="image/*,video/*,.pdf"
              onChange={(e) => void handleUploadFiles(e.target.files)}
              className="hidden"
            />
          </div>

          {uploadError && (
            <p className="mt-3 text-xs font-medium text-rose-600 dark:text-rose-400">
              {uploadError}
            </p>
          )}
        </section>
      )}

      {/* Filter Tabs */}
      <div className="mb-6 flex flex-wrap items-center gap-2">
        {(
          [
            { key: "all", label: `All (${counts.all})` },
            { key: "pdf", label: `PDF Books & Docs (${counts.pdf})` },
            { key: "video", label: `Videos (${counts.video})` },
            { key: "image", label: `Images (${counts.image})` },
          ] as const
        ).map((tabItem) => (
          <button
            key={tabItem.key}
            type="button"
            onClick={() => setTab(tabItem.key)}
            className={`rounded-lg border px-4 py-1.5 text-xs font-medium transition-colors ${
              tab === tabItem.key
                ? "border-black/15 bg-[var(--accent)] font-semibold text-white"
                : "border-[var(--border)] bg-[var(--surface)] text-[var(--ink-muted)] hover:border-[var(--accent)]"
            }`}
          >
            {tabItem.label}
          </button>
        ))}
      </div>

      {/* Media Grid */}
      {filtered.length === 0 ? (
        <div className="paper-card rounded-xl p-12 text-center">
          <p className="text-sm text-[var(--ink-muted)]">
            No uploaded files in this tab yet.
          </p>
        </div>
      ) : (
        <div className="grid grid-cols-1 gap-5 sm:grid-cols-2 lg:grid-cols-3">
          {filtered.map((item) => {
            const prog = item.type === "pdf" ? pdfProgress[item.filename] : undefined;
            const progPct =
              prog && prog.totalPages > 0
                ? Math.min(100, Math.round((prog.page / prog.totalPages) * 100))
                : 0;
            const readerHref = `/library/read/${encodeURIComponent(item.filename)}`;

            return (
              <div
                key={item.relPath}
                className="paper-card paper-card-hover flex flex-col overflow-hidden rounded-xl"
              >
                {/* Thumbnail */}
                {item.type === "pdf" ? (
                  <Link
                    href={readerHref}
                    className="relative flex h-44 cursor-pointer items-center justify-center overflow-hidden bg-[var(--surface-soft)] transition-colors"
                  >
                    <div className="flex flex-col items-center gap-2 text-[var(--accent)]">
                      <BookOpen className="h-10 w-10" />
                      <span className="rounded-lg bg-[var(--accent)] px-3.5 py-1 text-xs font-semibold text-white shadow-xs">
                        {prog
                          ? `${t.library.continueReading} (${prog.page}/${prog.totalPages})`
                          : t.library.openReader}
                      </span>
                    </div>

                    <span className="absolute left-3 top-3 inline-flex items-center gap-1 rounded-full bg-black/65 px-2.5 py-0.5 text-[0.625rem] font-semibold uppercase text-white">
                      <FileText className="h-3 w-3" />
                      pdf
                    </span>
                  </Link>
                ) : (
                  <div
                    onClick={() => setPreviewItem(item)}
                    className="relative flex h-44 cursor-pointer items-center justify-center overflow-hidden bg-[var(--surface-soft)]"
                  >
                    {item.type === "image" ? (
                      <img
                        src={item.url}
                        alt={item.title || item.filename}
                        className="h-full w-full object-contain p-2"
                      />
                    ) : (
                      <div className="flex flex-col items-center gap-2 text-[var(--accent)]">
                        <Film className="h-10 w-10" />
                        <span className="rounded-lg bg-[var(--accent-soft)] px-3 py-1 text-xs font-semibold text-[var(--accent)]">
                          Click to Play Video
                        </span>
                      </div>
                    )}

                    <span className="absolute left-3 top-3 inline-flex items-center gap-1 rounded-full bg-black/65 px-2.5 py-0.5 text-[0.625rem] font-semibold uppercase text-white">
                      {item.type === "image" && <ImageIcon className="h-3 w-3" />}
                      {item.type === "video" && <Film className="h-3 w-3" />}
                      {item.type}
                    </span>
                  </div>
                )}

                {/* Meta + Actions */}
                <div className="flex flex-1 flex-col justify-between p-4">
                  <div>
                    {editingPath === item.relPath ? (
                      <form
                        onSubmit={(e) => {
                          e.preventDefault();
                          void handleSaveEdit(item);
                        }}
                        className="space-y-2"
                      >
                        <input
                          type="text"
                          value={editTitle}
                          onChange={(e) => setEditTitle(e.target.value)}
                          autoFocus
                          className="w-full rounded-lg border border-[var(--accent)] bg-[var(--bg)] px-2.5 py-1.5 text-xs font-medium text-[var(--ink)] focus:outline-none"
                          placeholder="Title..."
                        />
                        <div className="flex items-center gap-1.5">
                          <select
                            value={editCategory}
                            onChange={(e) => setEditCategory(e.target.value)}
                            className="min-w-0 flex-1 rounded-lg border border-[var(--border)] bg-[var(--bg)] px-2 py-1 text-[0.6875rem] text-[var(--ink)] focus:border-[var(--accent)] focus:outline-none"
                          >
                            {categories.map((c) => (
                              <option key={c.slug} value={c.slug}>
                                {c.name}
                              </option>
                            ))}
                          </select>
                          <button
                            type="submit"
                            disabled={savingEdit || !editTitle.trim()}
                            className="rounded-lg bg-[var(--accent)] px-2.5 py-1 text-[0.6875rem] font-semibold text-white hover:bg-[var(--accent-hover)] disabled:opacity-50"
                          >
                            {savingEdit ? "…" : "Save"}
                          </button>
                          <button
                            type="button"
                            onClick={() => setEditingPath(null)}
                            className="rounded-lg border border-[var(--border)] px-2 py-1 text-[0.6875rem] text-[var(--ink-muted)] hover:text-[var(--ink)]"
                          >
                            <X className="h-3.5 w-3.5" />
                          </button>
                        </div>
                      </form>
                    ) : (
                      <h3
                        className="truncate text-sm font-semibold text-[var(--ink)]"
                        title={item.title || item.filename}
                      >
                        {item.title || item.filename}
                      </h3>
                    )}
                    <div className="mt-1 flex items-center gap-2 text-xs text-[var(--ink-muted)]">
                      <span>{formatBytes(item.size)}</span>
                      {item.category && (
                        <>
                          <span>·</span>
                          <span>{item.category}</span>
                        </>
                      )}
                      {prog && (
                        <>
                          <span>·</span>
                          <span className="font-medium text-[var(--accent)]">
                            {progPct}%
                          </span>
                        </>
                      )}
                    </div>

                    {prog && (
                      <div className="mt-2 h-1.5 w-full overflow-hidden rounded-full bg-[var(--surface-soft)]">
                        <div
                          className="h-full bg-[var(--accent)]"
                          style={{ width: `${progPct}%` }}
                        />
                      </div>
                    )}
                  </div>

                  <div className="mt-4 flex items-center justify-between gap-2 border-t border-dashed border-[var(--border)] pt-3">
                    <div className="flex items-center gap-1.5">
                      {item.type === "pdf" && (
                        <Link
                          href={readerHref}
                          className="inline-flex items-center gap-1 rounded-lg bg-[var(--accent)] px-2.5 py-1.5 text-xs font-semibold text-white hover:bg-[var(--accent-hover)]"
                        >
                          <BookOpen className="h-3.5 w-3.5" />
                          <span>{prog ? t.library.continueBtn : t.library.readBtn}</span>
                        </Link>
                      )}
                      <button
                        type="button"
                        onClick={() => handleCopySnippet(item)}
                        className="inline-flex items-center gap-1.5 rounded-lg border border-[var(--border)] px-2.5 py-1.5 text-xs font-medium text-[var(--ink)] hover:border-[var(--accent)]"
                      >
                        {copiedPath === item.relPath ? (
                          <>
                            <Check className="h-3.5 w-3.5 text-[var(--accent)]" />
                            <span>{t.library.copiedBtn}</span>
                          </>
                        ) : (
                          <>
                            <Copy className="h-3.5 w-3.5" />
                            <span>{t.library.embedBtn}</span>
                          </>
                        )}
                      </button>
                    </div>

                    <div className="flex items-center gap-1">
                      {!readOnly && (
                        <button
                          type="button"
                          onClick={() => startEditing(item)}
                          className="rounded-lg p-1.5 text-zinc-500 hover:bg-zinc-100 hover:text-[var(--accent)] dark:hover:bg-zinc-800"
                          title="Edit title & category"
                        >
                          <Pencil className="h-4 w-4" />
                        </button>
                      )}
                      <button
                        type="button"
                        onClick={() => setPreviewItem(item)}
                        className="rounded-lg p-1.5 text-zinc-500 hover:bg-zinc-100 hover:text-zinc-900 dark:hover:bg-zinc-800 dark:hover:text-zinc-100"
                        title="Quick Modal Preview"
                      >
                        <Eye className="h-4 w-4" />
                      </button>
                      {!readOnly && (
                        <button
                          type="button"
                          onClick={() => handleDelete(item)}
                          className="rounded-lg p-1.5 text-zinc-400 hover:bg-rose-50 hover:text-rose-600 dark:hover:bg-rose-950/40"
                          title="Delete file"
                        >
                          <Trash2 className="h-4 w-4" />
                        </button>
                      )}
                    </div>
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      )}

      {/* Preview Modal */}
      {previewItem && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/80 p-4 backdrop-blur-xs"
          onClick={() => setPreviewItem(null)}
        >
          <div
            className="flex h-[88vh] w-full max-w-5xl flex-col overflow-hidden rounded-2xl border border-zinc-200 bg-white dark:border-zinc-800 dark:bg-[#141821]"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between border-b border-zinc-200 px-5 py-3 dark:border-zinc-800">
              <div className="min-w-0">
                <h3 className="truncate text-sm font-semibold text-zinc-900 dark:text-zinc-100">
                  {previewItem.title || previewItem.filename}
                </h3>
                <p className="truncate font-mono text-[0.6875rem] text-zinc-400">
                  {previewItem.markdownSnippet}
                </p>
              </div>
              <button
                type="button"
                onClick={() => setPreviewItem(null)}
                className="rounded-lg p-1.5 text-zinc-500 hover:bg-zinc-100 dark:hover:bg-zinc-800"
              >
                <X className="h-5 w-5" />
              </button>
            </div>

            <div className="flex flex-1 items-center justify-center overflow-auto bg-zinc-100 p-4 dark:bg-zinc-950">
              {previewItem.type === "image" && (
                <img
                  src={previewItem.url}
                  alt={previewItem.title || previewItem.filename}
                  className="max-h-full max-w-full rounded-lg object-contain"
                />
              )}
              {previewItem.type === "video" && (
                <video
                  src={previewItem.url}
                  controls
                  autoPlay
                  className="max-h-full max-w-full rounded-lg bg-black"
                />
              )}
              {previewItem.type === "pdf" && (
                <iframe
                  src={`${previewItem.url}#view=FitH`}
                  title={previewItem.title || previewItem.filename}
                  className="h-full w-full rounded-lg bg-white"
                />
              )}
            </div>
          </div>
        </div>
      )}
    </main>
  );
}

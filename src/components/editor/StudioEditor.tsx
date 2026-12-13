"use client";

import React, { useCallback, useEffect, useMemo, useRef, useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import {
  AlertCircle,
  ArrowLeft,
  Bold,
  BookOpen,
  ChevronDown,
  ChevronUp,
  Code,
  Code2,
  Download,
  Eye,
  FileText,
  Film,
  FolderOpen,
  Heading2,
  Heading3,
  Image as ImageIcon,
  Italic,
  List,
  ListOrdered,
  PenLine,
  Plus,
  Quote,
  Save,
  Sigma,
  SplitSquareHorizontal,
  Table,
  Trash2,
  UploadCloud,
  Workflow,
  X,
} from "lucide-react";
import type { Category, ContentLang, MediaItem, PostStatus } from "@/lib/types";
import { estimateReadingTime, slugify } from "@/lib/slugify";
import { useLocale } from "../LocaleProvider";
import { MarkdownRenderer } from "../markdown/MarkdownRenderer";
import { DIAGRAM_TEMPLATES } from "./diagramTemplates";
import { MediaDrawer } from "./MediaDrawer";

export interface StudioEditorProps {
  mode: "post" | "chapter";
  readOnly: boolean;
  categories?: Category[];
  initialSlug?: string;
  initialTitle?: string;
  initialExcerpt?: string;
  initialCategory?: string;
  initialTags?: string[];
  initialCoverImage?: string;
  initialStatus?: PostStatus;
  initialSeries?: string;
  initialSeriesPart?: number;
  initialLang?: ContentLang;
  initialTranslationSlug?: string;
  initialContent?: string;
  // Book chapter specifics
  bookSlug?: string;
  bookTitle?: string;
  existingParts?: string[];
  initialPart?: string;
  initialOrder?: number;
}

const CODE_LANGUAGES = [
  { id: "java", label: "Java" },
  { id: "typescript", label: "TypeScript" },
  { id: "python", label: "Python" },
  { id: "go", label: "Go" },
  { id: "sql", label: "SQL" },
  { id: "bash", label: "Bash / Shell" },
  { id: "yaml", label: "YAML" },
  { id: "dockerfile", label: "Dockerfile" },
  { id: "json", label: "JSON" },
  { id: "cpp", label: "C++" },
];

export function StudioEditor({
  mode,
  readOnly,
  categories: initialCategories = [],
  initialSlug,
  initialTitle = "",
  initialExcerpt = "",
  initialCategory,
  initialTags = [],
  initialCoverImage = "",
  initialStatus = "published",
  initialSeries = "",
  initialSeriesPart,
  initialLang = "en",
  initialTranslationSlug = "",
  initialContent = "",
  bookSlug,
  bookTitle,
  existingParts = [],
  initialPart = "Chapters",
  initialOrder = 1,
}: StudioEditorProps) {
  const router = useRouter();
  const { t } = useLocale();
  const textareaRef = useRef<HTMLTextAreaElement>(null);
  const imageInputRef = useRef<HTMLInputElement>(null);
  const coverInputRef = useRef<HTMLInputElement>(null);
  const videoInputRef = useRef<HTMLInputElement>(null);
  const pdfInputRef = useRef<HTMLInputElement>(null);

  const isEditing = Boolean(initialSlug);
  const draftStorageKey = `folio-draft:${mode}:${bookSlug ?? "blog"}:${initialSlug ?? "new"}`;

  const [categories, setCategories] = useState<Category[]>(initialCategories);
  const [title, setTitle] = useState(initialTitle);
  const [slug, setSlug] = useState(initialSlug ?? "");
  const [slugManuallyEdited, setSlugManuallyEdited] = useState(Boolean(initialSlug));
  const [excerpt, setExcerpt] = useState(initialExcerpt);
  const [category, setCategory] = useState(
    initialCategory || initialCategories[0]?.slug || "backend"
  );
  const [tagsText, setTagsText] = useState(initialTags.join(", "));
  const [coverImage, setCoverImage] = useState(initialCoverImage);
  const [status, setStatus] = useState<PostStatus>(initialStatus);
  const [seriesName, setSeriesName] = useState(initialSeries);
  const [seriesPart, setSeriesPart] = useState<string>(
    initialSeriesPart ? String(initialSeriesPart) : ""
  );
  const [postLang, setPostLang] = useState<ContentLang>(initialLang);
  const [translationSlug, setTranslationSlug] = useState(initialTranslationSlug);
  const [part, setPart] = useState(initialPart);
  const [order, setOrder] = useState(initialOrder);
  const [content, setContent] = useState(initialContent);
  const [previewContent, setPreviewContent] = useState(initialContent);

  const [viewMode, setViewMode] = useState<"write" | "split" | "preview">("split");
  const [metaExpanded, setMetaExpanded] = useState(true);
  const [saving, setSaving] = useState(false);
  const [uploadingLabel, setUploadingLabel] = useState<string | null>(null);
  const [statusMsg, setStatusMsg] = useState<string | null>(null);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const [restoredDraftPrompt, setRestoredDraftPrompt] = useState(false);

  // Popovers & Drawers
  const [diagramMenuOpen, setDiagramMenuOpen] = useState(false);
  const [codeMenuOpen, setCodeMenuOpen] = useState(false);
  const [calloutMenuOpen, setCalloutMenuOpen] = useState(false);
  const [videoModalOpen, setVideoModalOpen] = useState(false);
  const [videoUrlInput, setVideoUrlInput] = useState("");
  const [videoTitleInput, setVideoTitleInput] = useState("");
  const [mediaDrawerOpen, setMediaDrawerOpen] = useState(false);
  const [newCategoryOpen, setNewCategoryOpen] = useState(false);
  const [newCatName, setNewCatName] = useState("");
  const [newCatColor, setNewCatColor] = useState("#059669");

  // Auto-generate slug when creating new document
  useEffect(() => {
    if (!slugManuallyEdited && title.trim()) {
      const base = slugify(title);
      if (mode === "chapter") {
        const prefix = String(Math.max(1, order)).padStart(2, "0");
        setSlug(`${prefix}-${base}`);
      } else {
        setSlug(base);
      }
    }
  }, [title, slugManuallyEdited, mode, order]);

  // Debounce preview rendering for snappy typing
  useEffect(() => {
    const timer = setTimeout(() => {
      setPreviewContent(content);
    }, 220);
    return () => clearTimeout(timer);
  }, [content]);

  // Check localStorage draft on mount
  useEffect(() => {
    try {
      const raw = localStorage.getItem(draftStorageKey);
      if (!raw) return;
      const saved = JSON.parse(raw) as { title?: string; content?: string; savedAt?: number };
      if (
        saved.content &&
        saved.content !== initialContent &&
        saved.content.trim().length > 0
      ) {
        setRestoredDraftPrompt(true);
      }
    } catch {
      // Ignore storage errors
    }
  }, [draftStorageKey, initialContent]);

  // Auto-save to localStorage
  useEffect(() => {
    const timer = setTimeout(() => {
      try {
        if (title.trim() || content.trim()) {
          localStorage.setItem(
            draftStorageKey,
            JSON.stringify({ title, excerpt, content, savedAt: Date.now() })
          );
        }
      } catch {
        // Ignore storage quota errors
      }
    }, 900);
    return () => clearTimeout(timer);
  }, [draftStorageKey, title, excerpt, content]);

  const restoreLocalDraft = () => {
    try {
      const raw = localStorage.getItem(draftStorageKey);
      if (!raw) return;
      const saved = JSON.parse(raw) as { title?: string; excerpt?: string; content?: string };
      if (saved.title !== undefined) setTitle(saved.title);
      if (saved.excerpt !== undefined) setExcerpt(saved.excerpt);
      if (saved.content !== undefined) {
        setContent(saved.content);
        setPreviewContent(saved.content);
      }
      setRestoredDraftPrompt(false);
    } catch {
      setRestoredDraftPrompt(false);
    }
  };

  const dismissLocalDraft = () => {
    try {
      localStorage.removeItem(draftStorageKey);
    } catch {
      // Ignore
    }
    setRestoredDraftPrompt(false);
  };

  const insertAtCursor = useCallback(
    (snippet: string, wrap?: [string, string]) => {
      const el = textareaRef.current;
      if (!el) {
        setContent((prev) => (prev ? `${prev}\n\n${snippet}` : snippet));
        return;
      }

      const start = el.selectionStart ?? content.length;
      const end = el.selectionEnd ?? content.length;
      const selected = content.slice(start, end);

      let nextText: string;
      let cursorStart: number;
      let cursorEnd: number;

      if (wrap) {
        const inner = selected || snippet;
        const replacement = `${wrap[0]}${inner}${wrap[1]}`;
        nextText = content.slice(0, start) + replacement + content.slice(end);
        cursorStart = start + wrap[0].length;
        cursorEnd = cursorStart + inner.length;
      } else {
        const needsLeadingNewline =
          snippet.includes("\n") && start > 0 && content[start - 1] !== "\n";
        const prefix = needsLeadingNewline ? "\n\n" : "";
        const suffix = snippet.includes("\n") ? "\n\n" : "";
        const replacement = `${prefix}${snippet}${suffix}`;
        nextText = content.slice(0, start) + replacement + content.slice(end);
        cursorStart = start + replacement.length;
        cursorEnd = cursorStart;
      }

      setContent(nextText);
      requestAnimationFrame(() => {
        el.focus();
        el.setSelectionRange(cursorStart, cursorEnd);
      });
    },
    [content]
  );

  const uploadAndInsert = async (file: File, target: "body" | "cover" = "body") => {
    if (readOnly) {
      setErrorMsg("Uploads are disabled in read-only mode.");
      return;
    }
    setUploadingLabel(`Uploading ${file.name}…`);
    setErrorMsg(null);
    try {
      const fd = new FormData();
      fd.append("file", file);
      if (mode === "post" && category) fd.append("category", category);

      const res = await fetch("/api/upload", { method: "POST", body: fd });
      const data = (await res.json()) as MediaItem & { error?: string };
      if (!res.ok) {
        throw new Error(data.error || "Upload failed");
      }

      if (target === "cover") {
        setCoverImage(data.url);
        setStatusMsg("Cover image uploaded.");
      } else {
        insertAtCursor(data.markdownSnippet);
        setStatusMsg(`Inserted ${data.type}: ${data.filename}`);
      }
      setTimeout(() => setStatusMsg(null), 2500);
    } catch (err) {
      setErrorMsg(err instanceof Error ? err.message : "Upload failed");
    } finally {
      setUploadingLabel(null);
    }
  };

  const handleDrop = (e: React.DragEvent<HTMLTextAreaElement>) => {
    const files = e.dataTransfer?.files;
    if (files && files.length > 0) {
      e.preventDefault();
      void uploadAndInsert(files[0], "body");
    }
  };

  const handlePaste = (e: React.ClipboardEvent<HTMLTextAreaElement>) => {
    const files = e.clipboardData?.files;
    if (files && files.length > 0) {
      e.preventDefault();
      void uploadAndInsert(files[0], "body");
    }
  };

  const handleDownloadMarkdown = () => {
    const frontmatterLines = [
      "---",
      `title: "${title.replace(/"/g, '\\"')}"`,
      excerpt ? `excerpt: "${excerpt.replace(/"/g, '\\"')}"` : null,
      mode === "post" ? `category: "${category}"` : `part: "${part}"`,
      mode === "chapter" ? `order: ${order}` : null,
      `status: "${status}"`,
      "---",
      "",
    ].filter((l) => l !== null);

    const blob = new Blob([frontmatterLines.join("\n") + content], {
      type: "text/markdown;charset=utf-8",
    });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = `${slug || "note"}.md`;
    a.click();
    URL.revokeObjectURL(url);
  };

  const handleSave = useCallback(async () => {
    if (readOnly) {
      setErrorMsg("Read-only mode active: use 'Download .md' to export your work.");
      return;
    }
    if (!title.trim()) {
      setErrorMsg("Please enter a title before saving.");
      return;
    }

    setSaving(true);
    setErrorMsg(null);
    setStatusMsg(null);

    try {
      const tags = tagsText
        .split(",")
        .map((t) => t.trim())
        .filter(Boolean);

      if (mode === "post") {
        const endpoint = isEditing ? `/api/posts/${initialSlug}` : "/api/posts";
        const method = isEditing ? "PUT" : "POST";
        const res = await fetch(endpoint, {
          method,
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            title: title.trim(),
            slug: slug.trim() || undefined,
            excerpt: excerpt.trim(),
            category,
            tags,
            coverImage: coverImage.trim() || undefined,
            status,
            series: seriesName.trim() || undefined,
            part: seriesPart.trim() ? Number(seriesPart) : undefined,
            lang: postLang,
            translationSlug: translationSlug.trim() || undefined,
            content,
          }),
        });
        const data = (await res.json()) as { post?: { slug: string }; error?: string };
        if (!res.ok || !data.post) {
          throw new Error(data.error || "Failed to save post");
        }
        try {
          localStorage.removeItem(draftStorageKey);
        } catch {
          // Ignore
        }
        setStatusMsg("Saved!");
        router.push(`/posts/${data.post.slug}`);
        router.refresh();
      } else {
        if (!bookSlug) throw new Error("Missing bookSlug");
        const endpoint = isEditing
          ? `/api/books/${bookSlug}/chapters/${initialSlug}`
          : `/api/books/${bookSlug}/chapters`;
        const method = isEditing ? "PUT" : "POST";
        const res = await fetch(endpoint, {
          method,
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            title: title.trim(),
            slug: slug.trim() || undefined,
            part: part.trim() || "Chapters",
            order: Number(order) || 1,
            excerpt: excerpt.trim(),
            status,
            content,
          }),
        });
        const data = (await res.json()) as {
          chapter?: { slug: string };
          error?: string;
        };
        if (!res.ok || !data.chapter) {
          throw new Error(data.error || "Failed to save chapter");
        }
        try {
          localStorage.removeItem(draftStorageKey);
        } catch {
          // Ignore
        }
        setStatusMsg("Saved!");
        router.push(`/books/${bookSlug}/${data.chapter.slug}`);
        router.refresh();
      }
    } catch (err) {
      setErrorMsg(err instanceof Error ? err.message : "Save failed");
    } finally {
      setSaving(false);
    }
  }, [
    readOnly,
    title,
    tagsText,
    mode,
    isEditing,
    initialSlug,
    slug,
    excerpt,
    category,
    coverImage,
    status,
    seriesName,
    seriesPart,
    content,
    draftStorageKey,
    router,
    bookSlug,
    part,
    order,
  ]);

  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === "s") {
        e.preventDefault();
        void handleSave();
      }
    };
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [handleSave]);

  const handleDelete = async () => {
    if (!isEditing || !initialSlug || readOnly) return;
    if (!window.confirm(`Delete "${title || initialSlug}"? This cannot be undone.`)) {
      return;
    }
    setSaving(true);
    try {
      const endpoint =
        mode === "post"
          ? `/api/posts/${initialSlug}`
          : `/api/books/${bookSlug}/chapters/${initialSlug}`;
      const res = await fetch(endpoint, { method: "DELETE" });
      if (!res.ok) {
        throw new Error("Delete failed");
      }
      try {
        localStorage.removeItem(draftStorageKey);
      } catch {
        // Ignore
      }
      router.push(mode === "post" ? "/" : `/books/${bookSlug}`);
      router.refresh();
    } catch (err) {
      setErrorMsg(err instanceof Error ? err.message : "Delete failed");
      setSaving(false);
    }
  };

  const handleAddInlineCategory = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!newCatName.trim()) return;
    const res = await fetch("/api/categories", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ name: newCatName.trim(), color: newCatColor }),
    });
    const data = (await res.json()) as { category?: Category; error?: string };
    if (res.ok && data.category) {
      setCategories((prev) => [...prev, data.category!]);
      setCategory(data.category.slug);
      setNewCatName("");
      setNewCategoryOpen(false);
    }
  };

  const wordCount = useMemo(
    () => content.trim().split(/\s+/).filter(Boolean).length,
    [content]
  );
  const readingMinutes = useMemo(() => estimateReadingTime(content), [content]);

  const backHref =
    mode === "post"
      ? initialSlug
        ? `/posts/${initialSlug}`
        : "/"
      : initialSlug
        ? `/books/${bookSlug}/${initialSlug}`
        : `/books/${bookSlug}`;

  return (
    <div className="flex min-h-[calc(100vh-4rem)] flex-col bg-[var(--bg)]">
      {/* Top Studio Header */}
      <div className="sticky top-16 z-30 border-b border-[var(--border)] bg-[var(--surface)]/95 px-4 py-2.5 backdrop-blur-md sm:px-6">
        <div className="mx-auto flex max-w-[1440px] flex-wrap items-center justify-between gap-3">
          <div className="flex items-center gap-3">
            <Link
              href={backHref}
              className="inline-flex items-center gap-1.5 rounded-lg px-2.5 py-1.5 text-xs font-medium text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
            >
              <ArrowLeft className="h-3.5 w-3.5" />
              <span>{t.editor.back}</span>
            </Link>

            {mode === "chapter" && bookTitle && (
              <span className="hidden items-center gap-1.5 rounded-full bg-[var(--accent-soft)] px-3 py-1 text-xs font-semibold text-[var(--accent)] sm:inline-flex">
                <BookOpen className="h-3.5 w-3.5" />
                {bookTitle}
              </span>
            )}

            <span className="text-xs text-[var(--ink-muted)]">
              {wordCount} words · {readingMinutes} min
            </span>

            {uploadingLabel && (
              <span className="inline-flex items-center gap-1.5 rounded-full bg-[var(--accent-soft)] px-2.5 py-1 text-xs font-medium text-[var(--accent)]">
                <UploadCloud className="h-3.5 w-3.5 animate-pulse" />
                {uploadingLabel}
              </span>
            )}
            {statusMsg && (
              <span className="text-xs font-medium text-[var(--accent)]">
                {statusMsg}
              </span>
            )}
          </div>

          <div className="flex flex-wrap items-center gap-2">
            {/* View Mode Toggle */}
            <div className="inline-flex rounded-lg border border-[var(--border)] bg-[var(--bg)] p-0.5 text-xs">
              <button
                type="button"
                onClick={() => setViewMode("write")}
                className={`inline-flex items-center gap-1 rounded-md px-2.5 py-1 font-medium transition-colors ${
                  viewMode === "write"
                    ? "bg-[var(--accent)] text-white"
                    : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                }`}
              >
                <PenLine className="h-3.5 w-3.5" />
                <span className="hidden sm:inline">{t.editor.write}</span>
              </button>
              <button
                type="button"
                onClick={() => setViewMode("split")}
                className={`inline-flex items-center gap-1 rounded-md px-2.5 py-1 font-medium transition-colors ${
                  viewMode === "split"
                    ? "bg-[var(--accent)] text-white"
                    : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                }`}
              >
                <SplitSquareHorizontal className="h-3.5 w-3.5" />
                <span className="hidden sm:inline">{t.editor.split}</span>
              </button>
              <button
                type="button"
                onClick={() => setViewMode("preview")}
                className={`inline-flex items-center gap-1 rounded-md px-2.5 py-1 font-medium transition-colors ${
                  viewMode === "preview"
                    ? "bg-[var(--accent)] text-white"
                    : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                }`}
              >
                <Eye className="h-3.5 w-3.5" />
                <span className="hidden sm:inline">{t.editor.preview}</span>
              </button>
            </div>

            {/* Publish / Draft Selector */}
            <select
              value={status}
              onChange={(e) => setStatus(e.target.value as PostStatus)}
              className="rounded-lg border border-[var(--border)] bg-[var(--surface)] px-2.5 py-1.5 text-xs font-medium text-[var(--ink)] focus:border-[var(--accent)] focus:outline-none"
            >
              <option value="published">{t.editor.published}</option>
              <option value="draft">{t.editor.draft}</option>
            </select>

            <button
              type="button"
              onClick={handleDownloadMarkdown}
              title="Export .md file"
              className="inline-flex items-center gap-1 rounded-lg border border-[var(--border)] bg-[var(--surface)] px-2.5 py-1.5 text-xs font-medium text-[var(--ink)] hover:border-[var(--accent)]"
            >
              <Download className="h-3.5 w-3.5" />
              <span className="hidden md:inline">.md</span>
            </button>

            {isEditing && !readOnly && (
              <button
                type="button"
                onClick={handleDelete}
                disabled={saving}
                title="Delete"
                className="rounded-lg border border-[var(--border)] p-1.5 text-[var(--ink-muted)] hover:border-rose-400 hover:bg-rose-50 hover:text-rose-600 dark:hover:bg-rose-950/40"
              >
                <Trash2 className="h-3.5 w-3.5" />
              </button>
            )}

            {!readOnly && (
              <button
                type="button"
                onClick={handleSave}
                disabled={saving}
                className="inline-flex items-center gap-1.5 rounded-lg border border-black/15 bg-[var(--accent)] px-4 py-1.5 text-xs font-semibold text-white shadow-[2px_2px_0_0_var(--shadow-color)] transition-colors hover:bg-[var(--accent-hover)] disabled:opacity-50"
              >
                <Save className="h-3.5 w-3.5" />
                <span>
                  {saving ? t.editor.saving : isEditing ? t.editor.update : t.editor.publish}
                </span>
              </button>
            )}
          </div>
        </div>
      </div>

      {/* Notices */}
      {(readOnly || errorMsg || restoredDraftPrompt) && (
        <div className="mx-auto mt-3 w-full max-w-[1440px] space-y-2 px-4 sm:px-6">
          {readOnly && (
            <div className="flex items-center justify-between gap-3 rounded-xl border border-amber-300 bg-amber-50 px-4 py-2.5 text-xs text-amber-900 dark:border-amber-900 dark:bg-amber-950/40 dark:text-amber-200">
              <span>
                Read-only filesystem detected. You can preview live Markdown &amp; diagrams here and click <strong>.md</strong> to download your file for Git commit.
              </span>
            </div>
          )}

          {errorMsg && (
            <div className="flex items-center justify-between gap-2 rounded-xl border border-rose-300 bg-rose-50 px-4 py-2.5 text-xs text-rose-800 dark:border-rose-900 dark:bg-rose-950/50 dark:text-rose-200">
              <span className="inline-flex items-center gap-2">
                <AlertCircle className="h-4 w-4 shrink-0" />
                {errorMsg}
              </span>
              <button type="button" onClick={() => setErrorMsg(null)}>
                <X className="h-3.5 w-3.5" />
              </button>
            </div>
          )}

          {restoredDraftPrompt && (
            <div className="paper-card flex items-center justify-between gap-3 rounded-xl px-4 py-2.5 text-xs text-[var(--ink)]">
              <span>Found an unsaved local draft in your browser. Restore it?</span>
              <div className="flex items-center gap-2">
                <button
                  type="button"
                  onClick={restoreLocalDraft}
                  className="rounded-lg bg-[var(--accent)] px-2.5 py-1 font-semibold text-white hover:bg-[var(--accent-hover)]"
                >
                  Restore Draft
                </button>
                <button
                  type="button"
                  onClick={dismissLocalDraft}
                  className="rounded-lg px-2 py-1 text-[var(--ink-muted)] hover:bg-[var(--surface-soft)]"
                >
                  Dismiss
                </button>
              </div>
            </div>
          )}
        </div>
      )}

      {/* Metadata Panel */}
      <div className="mx-auto w-full max-w-[1440px] px-4 pt-4 sm:px-6">
        <div className="paper-card rounded-2xl p-4">
          <div className="flex items-center justify-between gap-3">
            <input
              type="text"
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder={
                mode === "post"
                  ? t.editor.titlePlaceholderPost
                  : t.editor.titlePlaceholderChapter
              }
              className="w-full bg-transparent font-serif text-2xl font-bold text-[var(--ink)] placeholder-[var(--ink-muted)]/60 focus:outline-none sm:text-3xl"
            />
            <button
              type="button"
              onClick={() => setMetaExpanded((v) => !v)}
              className="shrink-0 rounded-lg border border-[var(--border)] bg-[var(--bg)] px-2.5 py-1 text-xs font-medium text-[var(--ink-muted)] hover:border-[var(--accent)] hover:text-[var(--ink)]"
            >
              {metaExpanded ? (
                <span className="inline-flex items-center gap-1">
                  Details <ChevronUp className="h-3.5 w-3.5" />
                </span>
              ) : (
                <span className="inline-flex items-center gap-1">
                  Details <ChevronDown className="h-3.5 w-3.5" />
                </span>
              )}
            </button>
          </div>

          {metaExpanded && (
            <div className="mt-4 grid grid-cols-1 gap-3 border-t border-dashed border-[var(--border)] pt-4 sm:grid-cols-2 lg:grid-cols-4">
              <div className="sm:col-span-2">
                <label className="block text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                  Subtitle / Excerpt
                </label>
                <input
                  type="text"
                  value={excerpt}
                  onChange={(e) => setExcerpt(e.target.value)}
                  placeholder="Concise summary shown in feed & table of contents…"
                  className="mt-1 w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-1.5 text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:bg-[var(--surface)] focus:outline-none"
                />
              </div>

              <div>
                <label className="block text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                  URL Slug
                </label>
                <input
                  type="text"
                  value={slug}
                  onChange={(e) => {
                    setSlugManuallyEdited(true);
                    setSlug(e.target.value);
                  }}
                  placeholder="auto-generated-from-title"
                  className="mt-1 w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-1.5 font-mono text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:bg-[var(--surface)] focus:outline-none"
                />
              </div>

              {mode === "post" ? (
                <>
                  <div>
                    <div className="flex items-center justify-between">
                      <label className="block text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                        Category
                      </label>
                      {!readOnly && (
                        <button
                          type="button"
                          onClick={() => setNewCategoryOpen((v) => !v)}
                          className="inline-flex items-center gap-0.5 text-[0.6875rem] font-semibold text-[var(--accent)] hover:underline"
                        >
                          <Plus className="h-3 w-3" /> New
                        </button>
                      )}
                    </div>
                    <select
                      value={category}
                      onChange={(e) => setCategory(e.target.value)}
                      className="mt-1 w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-1.5 text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:bg-[var(--surface)] focus:outline-none"
                    >
                      {categories.map((c) => (
                        <option key={c.slug} value={c.slug}>
                          {c.name}
                        </option>
                      ))}
                    </select>
                  </div>

                  <div className="sm:col-span-2">
                    <label className="block text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                      Tags (comma separated)
                    </label>
                    <input
                      type="text"
                      value={tagsText}
                      onChange={(e) => setTagsText(e.target.value)}
                      placeholder="redis, rate-limiter, distributed-systems"
                      className="mt-1 w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-1.5 text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:bg-[var(--surface)] focus:outline-none"
                    />
                  </div>

                  <div className="sm:col-span-2">
                    <label className="block text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                      Cover Image URL (optional)
                    </label>
                    <div className="mt-1 flex gap-2">
                      <input
                        type="text"
                        value={coverImage}
                        onChange={(e) => setCoverImage(e.target.value)}
                        placeholder="/api/media/images/cover.png or https://..."
                        className="w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-1.5 text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:bg-[var(--surface)] focus:outline-none"
                      />
                      {!readOnly && (
                        <>
                          <button
                            type="button"
                            onClick={() => coverInputRef.current?.click()}
                            className="shrink-0 rounded-lg border border-[var(--border)] bg-[var(--surface-soft)] px-3 py-1.5 text-xs font-medium text-[var(--ink)] hover:border-[var(--accent)]"
                          >
                            Upload
                          </button>
                          <input
                            ref={coverInputRef}
                            type="file"
                            accept="image/*"
                            onChange={(e) => {
                              const file = e.target.files?.[0];
                              if (file) void uploadAndInsert(file, "cover");
                              e.target.value = "";
                            }}
                            className="hidden"
                          />
                        </>
                      )}
                    </div>
                  </div>

                  <div>
                    <label className="block text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                      Series Name (optional)
                    </label>
                    <input
                      type="text"
                      value={seriesName}
                      onChange={(e) => setSeriesName(e.target.value)}
                      placeholder="e.g., Data Structures Mastery"
                      className="mt-1 w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-1.5 text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:bg-[var(--surface)] focus:outline-none"
                    />
                  </div>

                  <div>
                    <label className="block text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                      Series Part #
                    </label>
                    <input
                      type="number"
                      min={1}
                      value={seriesPart}
                      onChange={(e) => setSeriesPart(e.target.value)}
                      placeholder="1, 2, 3, 4"
                      className="mt-1 w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-1.5 text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:bg-[var(--surface)] focus:outline-none"
                    />
                  </div>

                  <div>
                    <label className="block text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                      Language (EN / VI)
                    </label>
                    <select
                      value={postLang}
                      onChange={(e) => setPostLang(e.target.value as ContentLang)}
                      className="mt-1 w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-1.5 text-xs font-semibold text-[var(--ink)] focus:border-[var(--accent)] focus:bg-[var(--surface)] focus:outline-none"
                    >
                      <option value="en">English (EN)</option>
                      <option value="vi">Tiếng Việt (VI)</option>
                    </select>
                  </div>

                  <div>
                    <label className="block text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                      Linked Translation (Slug)
                    </label>
                    <input
                      type="text"
                      value={translationSlug}
                      onChange={(e) => setTranslationSlug(e.target.value)}
                      placeholder="designing-distributed-rate-limiter"
                      className="mt-1 w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-1.5 font-mono text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:bg-[var(--surface)] focus:outline-none"
                    />
                  </div>
                </>
              ) : (
                <>
                  <div>
                    <label className="block text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                      Part / Section
                    </label>
                    <input
                      type="text"
                      list="existing-book-parts"
                      value={part}
                      onChange={(e) => setPart(e.target.value)}
                      placeholder="Part I: Foundations"
                      className="mt-1 w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-1.5 text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:bg-[var(--surface)] focus:outline-none"
                    />
                    <datalist id="existing-book-parts">
                      {existingParts.map((p) => (
                        <option key={p} value={p} />
                      ))}
                    </datalist>
                  </div>

                  <div>
                    <label className="block text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                      Chapter Order
                    </label>
                    <input
                      type="number"
                      min={1}
                      value={order}
                      onChange={(e) => setOrder(Number(e.target.value) || 1)}
                      className="mt-1 w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-1.5 text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:bg-[var(--surface)] focus:outline-none"
                    />
                  </div>
                </>
              )}
            </div>
          )}

          {newCategoryOpen && (
            <form
              onSubmit={handleAddInlineCategory}
              className="mt-3 flex flex-wrap items-center gap-2 rounded-xl border border-[var(--accent)]/40 bg-[var(--accent-soft)] p-3"
            >
              <input
                type="text"
                value={newCatName}
                onChange={(e) => setNewCatName(e.target.value)}
                placeholder="New category name (e.g., Security)"
                className="rounded-lg border border-[var(--border)] bg-[var(--surface)] px-3 py-1.5 text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:outline-none"
                required
              />
              <input
                type="color"
                value={newCatColor}
                onChange={(e) => setNewCatColor(e.target.value)}
                className="h-7 w-9 cursor-pointer rounded border border-[var(--border)] bg-[var(--surface)]"
              />
              <button
                type="submit"
                className="rounded-lg bg-[var(--accent)] px-3 py-1.5 text-xs font-semibold text-white hover:bg-[var(--accent-hover)]"
              >
                Add Category
              </button>
              <button
                type="button"
                onClick={() => setNewCategoryOpen(false)}
                className="rounded-lg px-2 py-1.5 text-xs text-[var(--ink-muted)] hover:text-[var(--ink)]"
              >
                Cancel
              </button>
            </form>
          )}
        </div>
      </div>

      {/* Rich Insert Toolbar */}
      <div className="mx-auto mt-3 w-full max-w-[1440px] px-4 sm:px-6">
        <div className="paper-card flex flex-wrap items-center gap-1 rounded-2xl px-3 py-2">
          <button
            type="button"
            onClick={() => insertAtCursor("## Section Heading")}
            title="Heading 2"
            className="rounded-lg p-1.5 text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
          >
            <Heading2 className="h-4 w-4" />
          </button>
          <button
            type="button"
            onClick={() => insertAtCursor("### Subsection")}
            title="Heading 3"
            className="rounded-lg p-1.5 text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
          >
            <Heading3 className="h-4 w-4" />
          </button>
          <button
            type="button"
            onClick={() => insertAtCursor("bold text", ["**", "**"])}
            title="Bold"
            className="rounded-lg p-1.5 text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
          >
            <Bold className="h-4 w-4" />
          </button>
          <button
            type="button"
            onClick={() => insertAtCursor("italic text", ["*", "*"])}
            title="Italic"
            className="rounded-lg p-1.5 text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
          >
            <Italic className="h-4 w-4" />
          </button>
          <button
            type="button"
            onClick={() => insertAtCursor("identifier", ["`", "`"])}
            title="Inline Code"
            className="rounded-lg p-1.5 text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
          >
            <Code className="h-4 w-4" />
          </button>
          <button
            type="button"
            onClick={() => insertAtCursor("- Item 1\n- Item 2\n- Item 3")}
            title="Bullet List"
            className="rounded-lg p-1.5 text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
          >
            <List className="h-4 w-4" />
          </button>
          <button
            type="button"
            onClick={() => insertAtCursor("1. Step one\n2. Step two\n3. Step three")}
            title="Ordered List"
            className="rounded-lg p-1.5 text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
          >
            <ListOrdered className="h-4 w-4" />
          </button>
          <button
            type="button"
            onClick={() =>
              insertAtCursor(
                "| Approach | Time Complexity | Space |\n| :--- | :--- | :--- |\n| Hash Map | $O(1)$ | $O(n)$ |"
              )
            }
            title="Insert Table"
            className="rounded-lg p-1.5 text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
          >
            <Table className="h-4 w-4" />
          </button>

          {/* Callout Dropdown */}
          <div className="relative">
            <button
              type="button"
              onClick={() => {
                setCalloutMenuOpen((v) => !v);
                setCodeMenuOpen(false);
                setDiagramMenuOpen(false);
              }}
              className="inline-flex items-center gap-1 rounded-lg px-2 py-1.5 text-xs font-medium text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
            >
              <Quote className="h-3.5 w-3.5" />
              <span className="hidden md:inline">Callout</span>
            </button>
            {calloutMenuOpen && (
              <div className="paper-card absolute left-0 top-full z-20 mt-1 w-44 rounded-xl py-1">
                {(["NOTE", "TIP", "IMPORTANT", "WARNING", "CAUTION"] as const).map((kind) => (
                  <button
                    key={kind}
                    type="button"
                    onClick={() => {
                      insertAtCursor(`> [!${kind}]\n> Key engineering insight here.`);
                      setCalloutMenuOpen(false);
                    }}
                    className="block w-full px-3 py-1.5 text-left text-xs font-medium text-[var(--ink)] hover:bg-[var(--surface-soft)]"
                  >
                    {kind}
                  </button>
                ))}
              </div>
            )}
          </div>

          <span className="mx-1 h-5 w-px bg-[var(--border)]" />

          {/* Code Block Picker */}
          <div className="relative">
            <button
              type="button"
              onClick={() => {
                setCodeMenuOpen((v) => !v);
                setDiagramMenuOpen(false);
                setCalloutMenuOpen(false);
              }}
              className="inline-flex items-center gap-1.5 rounded-lg px-2.5 py-1.5 text-xs font-medium text-[var(--ink)] hover:bg-[var(--surface-soft)]"
            >
              <Code2 className="h-3.5 w-3.5 text-sky-600 dark:text-sky-400" />
              <span>Code Block</span>
            </button>
            {codeMenuOpen && (
              <div className="paper-card absolute left-0 top-full z-20 mt-1 w-44 rounded-xl py-1">
                {CODE_LANGUAGES.map((lang) => (
                  <button
                    key={lang.id}
                    type="button"
                    onClick={() => {
                      insertAtCursor(`\`\`\`${lang.id}\n// Write ${lang.label} code here\n\`\`\``);
                      setCodeMenuOpen(false);
                    }}
                    className="block w-full px-3 py-1.5 text-left text-xs font-medium text-[var(--ink)] hover:bg-[var(--surface-soft)]"
                  >
                    {lang.label}
                  </button>
                ))}
              </div>
            )}
          </div>

          {/* Math Block */}
          <button
            type="button"
            onClick={() =>
              insertAtCursor(`$$\nT(n) = 2T\\left(\\frac{n}{2}\\right) + O(n) = O(n \\log n)\n$$`)
            }
            className="inline-flex items-center gap-1.5 rounded-lg px-2.5 py-1.5 text-xs font-medium text-[var(--ink)] hover:bg-[var(--surface-soft)]"
          >
            <Sigma className="h-3.5 w-3.5 text-purple-600 dark:text-purple-400" />
            <span>Math</span>
          </button>

          {/* Diagram / Flow Templates */}
          <div className="relative">
            <button
              type="button"
              onClick={() => {
                setDiagramMenuOpen((v) => !v);
                setCodeMenuOpen(false);
                setCalloutMenuOpen(false);
              }}
              className="inline-flex items-center gap-1.5 rounded-lg bg-[var(--accent-soft)] px-2.5 py-1.5 text-xs font-semibold text-[var(--accent)] hover:opacity-90"
            >
              <Workflow className="h-3.5 w-3.5" />
              <span>Diagram / Flow</span>
              <ChevronDown className="h-3 w-3" />
            </button>
            {diagramMenuOpen && (
              <div className="paper-card absolute left-0 top-full z-20 mt-1 w-72 rounded-xl py-1.5">
                {DIAGRAM_TEMPLATES.map((tpl) => (
                  <button
                    key={tpl.id}
                    type="button"
                    onClick={() => {
                      insertAtCursor(tpl.code);
                      setDiagramMenuOpen(false);
                    }}
                    className="block w-full px-3.5 py-2 text-left hover:bg-[var(--surface-soft)]"
                  >
                    <div className="text-xs font-semibold text-[var(--ink)]">
                      {tpl.label}
                    </div>
                    <div className="text-[0.6875rem] text-[var(--ink-muted)]">
                      {tpl.description}
                    </div>
                  </button>
                ))}
              </div>
            )}
          </div>

          <span className="mx-1 h-5 w-px bg-[var(--border)]" />

          {/* Image Upload */}
          <button
            type="button"
            onClick={() => imageInputRef.current?.click()}
            className="inline-flex items-center gap-1.5 rounded-lg px-2.5 py-1.5 text-xs font-medium text-[var(--ink)] hover:bg-[var(--surface-soft)]"
          >
            <ImageIcon className="h-3.5 w-3.5 text-amber-600 dark:text-amber-400" />
            <span>Image</span>
          </button>
          <input
            ref={imageInputRef}
            type="file"
            accept="image/*"
            onChange={(e) => {
              const file = e.target.files?.[0];
              if (file) void uploadAndInsert(file, "body");
              e.target.value = "";
            }}
            className="hidden"
          />

          {/* Video Upload / Embed */}
          <button
            type="button"
            onClick={() => setVideoModalOpen(true)}
            className="inline-flex items-center gap-1.5 rounded-lg px-2.5 py-1.5 text-xs font-medium text-[var(--ink)] hover:bg-[var(--surface-soft)]"
          >
            <Film className="h-3.5 w-3.5 text-indigo-600 dark:text-indigo-400" />
            <span>Video</span>
          </button>
          <input
            ref={videoInputRef}
            type="file"
            accept="video/*,.mp4,.webm,.mov,.ogg"
            onChange={(e) => {
              const file = e.target.files?.[0];
              if (file) {
                setVideoModalOpen(false);
                void uploadAndInsert(file, "body");
              }
              e.target.value = "";
            }}
            className="hidden"
          />

          {/* PDF Upload */}
          <button
            type="button"
            onClick={() => pdfInputRef.current?.click()}
            className="inline-flex items-center gap-1.5 rounded-lg px-2.5 py-1.5 text-xs font-medium text-[var(--ink)] hover:bg-[var(--surface-soft)]"
          >
            <FileText className="h-3.5 w-3.5 text-rose-600 dark:text-rose-400" />
            <span>PDF</span>
          </button>
          <input
            ref={pdfInputRef}
            type="file"
            accept=".pdf,application/pdf"
            onChange={(e) => {
              const file = e.target.files?.[0];
              if (file) void uploadAndInsert(file, "body");
              e.target.value = "";
            }}
            className="hidden"
          />

          {/* Media Vault Drawer */}
          <button
            type="button"
            onClick={() => setMediaDrawerOpen(true)}
            className="inline-flex items-center gap-1.5 rounded-lg px-2.5 py-1.5 text-xs font-medium text-[var(--ink)] hover:bg-[var(--surface-soft)]"
          >
            <FolderOpen className="h-3.5 w-3.5" />
            <span>Media Vault</span>
          </button>
        </div>
      </div>

      {/* Main Editor + Preview Workspace */}
      <div className="mx-auto mt-3 flex w-full max-w-[1440px] flex-1 flex-col px-4 pb-8 sm:px-6">
        <div
          className={`grid flex-1 gap-4 ${
            viewMode === "split" ? "grid-cols-1 lg:grid-cols-2" : "grid-cols-1"
          }`}
        >
          {viewMode !== "preview" && (
            <div className="paper-card flex flex-col overflow-hidden rounded-2xl">
              <div className="flex items-center justify-between border-b border-dashed border-[var(--border)] px-4 py-2 text-[0.6875rem] font-medium text-[var(--ink-muted)]">
                <span>Markdown Editor · Drag &amp; drop or paste images, videos, or PDFs</span>
                <span>⌘S to save</span>
              </div>
              <textarea
                ref={textareaRef}
                value={content}
                onChange={(e) => setContent(e.target.value)}
                onDrop={handleDrop}
                onPaste={handlePaste}
                placeholder={`Write your technical article or chapter here…\n\n- Use ## Headings for Table of Contents\n- Paste images, drop .mp4 videos or .pdf books directly\n- Insert Mermaid diagrams & flowcharts from the toolbar`}
                className="min-h-[58vh] w-full flex-1 resize-none bg-transparent p-5 font-mono text-sm leading-relaxed text-[var(--ink)] placeholder-[var(--ink-muted)]/60 focus:outline-none"
              />
            </div>
          )}

          {viewMode !== "write" && (
            <div className="paper-card flex flex-col overflow-hidden rounded-2xl">
              <div className="border-b border-dashed border-[var(--border)] px-4 py-2 text-[0.6875rem] font-medium text-[var(--ink-muted)]">
                {t.editor.livePreview}
              </div>
              <div className="max-h-[75vh] flex-1 overflow-y-auto p-6 sm:p-8">
                {title && (
                  <h1 className="mb-4 font-serif text-3xl font-bold text-[var(--ink)]">
                    {title}
                  </h1>
                )}
                {previewContent.trim() ? (
                  <MarkdownRenderer content={previewContent} fontMode="serif" />
                ) : (
                  <p className="text-sm italic text-[var(--ink-muted)]">
                    Live preview of headings, code highlighting, LaTeX math, Mermaid diagrams, videos, and PDFs appears here…
                  </p>
                )}
              </div>
            </div>
          )}
        </div>
      </div>

      {/* Video Modal */}
      {videoModalOpen && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4 backdrop-blur-xs"
          onClick={() => setVideoModalOpen(false)}
        >
          <div
            className="paper-card w-full max-w-md overflow-hidden rounded-2xl p-5"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between border-b border-dashed border-[var(--border)] pb-3">
              <h3 className="font-serif text-lg font-bold text-[var(--ink)]">
                Insert Video
              </h3>
              <button type="button" onClick={() => setVideoModalOpen(false)}>
                <X className="h-5 w-5 text-[var(--ink-muted)]" />
              </button>
            </div>

            <div className="mt-4 space-y-4">
              {!readOnly && (
                <div>
                  <p className="mb-2 text-xs font-semibold text-[var(--ink)]">
                    Option 1: Upload local video file (.mp4, .webm, .mov)
                  </p>
                  <button
                    type="button"
                    onClick={() => videoInputRef.current?.click()}
                    className="flex w-full items-center justify-center gap-2 rounded-xl border border-dashed border-[var(--accent)] bg-[var(--accent-soft)] px-4 py-3 text-xs font-semibold text-[var(--accent)] hover:opacity-90"
                  >
                    <UploadCloud className="h-4 w-4" />
                    Choose Video File from Computer
                  </button>
                </div>
              )}

              <div className="border-t border-dashed border-[var(--border)] pt-4">
                <p className="mb-2 text-xs font-semibold text-[var(--ink)]">
                  Option 2: Paste YouTube, Vimeo, or direct MP4 URL
                </p>
                <input
                  type="text"
                  value={videoTitleInput}
                  onChange={(e) => setVideoTitleInput(e.target.value)}
                  placeholder="Caption (e.g., Kafka Partition Walkthrough)"
                  className="mb-2 w-full rounded-xl border border-[var(--border)] bg-[var(--bg)] px-3 py-2 text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:outline-none"
                />
                <input
                  type="url"
                  value={videoUrlInput}
                  onChange={(e) => setVideoUrlInput(e.target.value)}
                  placeholder="https://www.youtube.com/watch?v=..."
                  className="w-full rounded-xl border border-[var(--border)] bg-[var(--bg)] px-3 py-2 text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:outline-none"
                />
                <div className="mt-3 flex justify-end">
                  <button
                    type="button"
                    onClick={() => {
                      if (!videoUrlInput.trim()) return;
                      const label = (videoTitleInput.trim() || "Video Walkthrough").replace(/[\[\]]/g, "");
                      insertAtCursor(`![${label}](${videoUrlInput.trim()})`);
                      setVideoUrlInput("");
                      setVideoTitleInput("");
                      setVideoModalOpen(false);
                    }}
                    className="rounded-xl bg-[var(--accent)] px-4 py-2 text-xs font-semibold text-white hover:bg-[var(--accent-hover)]"
                  >
                    Embed URL
                  </button>
                </div>
              </div>
            </div>
          </div>
        </div>
      )}

      {/* Media Vault Drawer */}
      <MediaDrawer
        open={mediaDrawerOpen}
        onClose={() => setMediaDrawerOpen(false)}
        onInsert={(snippet) => insertAtCursor(snippet)}
        readOnly={readOnly}
      />
    </div>
  );
}

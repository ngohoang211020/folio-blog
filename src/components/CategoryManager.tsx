"use client";

import React, { useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { BookOpen, FileText, Plus, Trash2, X } from "lucide-react";
import type { CategoryWithCounts } from "@/lib/types";
import { useLocale } from "./LocaleProvider";
import { CategoryIcon } from "./CategoryIcon";

interface CategoryManagerProps {
  categories: CategoryWithCounts[];
  readOnly: boolean;
}

const COLOR_SWATCHES = [
  "#059669",
  "#2563EB",
  "#EA580C",
  "#0891B2",
  "#4F46E5",
  "#9333EA",
  "#DC2626",
  "#0D9488",
  "#D97706",
  "#BE185D",
  "#334155",
];

const ICON_OPTIONS = [
  "server",
  "layout",
  "container",
  "network",
  "cloud",
  "sparkles",
  "coffee",
  "database",
  "binary",
  "git-branch",
  "blocks",
  "folder",
];

export function CategoryManager({
  categories,
  readOnly,
}: CategoryManagerProps) {
  const { t } = useLocale();
  const router = useRouter();
  const [modalOpen, setModalOpen] = useState(false);
  const [name, setName] = useState("");
  const [description, setDescription] = useState("");
  const [color, setColor] = useState(COLOR_SWATCHES[0]);
  const [icon, setIcon] = useState("folder");
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim()) return;
    setSubmitting(true);
    setError(null);
    try {
      const res = await fetch("/api/categories", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          name: name.trim(),
          description: description.trim(),
          color,
          icon,
        }),
      });
      const data = (await res.json()) as { error?: string };
      if (!res.ok) {
        setError(data.error || "Failed to add category.");
        setSubmitting(false);
        return;
      }
      setName("");
      setDescription("");
      setModalOpen(false);
      setSubmitting(false);
      router.refresh();
    } catch (err) {
      setError(err instanceof Error ? err.message : "Network error");
      setSubmitting(false);
    }
  };

  const handleDelete = async (cat: CategoryWithCounts) => {
    if (
      !window.confirm(
        `Remove topic "${cat.name}" from categories list? (Existing posts remain intact.)`
      )
    ) {
      return;
    }
    const res = await fetch(`/api/categories/${cat.slug}`, {
      method: "DELETE",
    });
    if (res.ok) {
      router.refresh();
    }
  };

  return (
    <main className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8">
      <div className="mb-8 flex flex-col gap-4 border-b border-dashed border-[var(--border)] pb-6 sm:flex-row sm:items-end sm:justify-between">
        <div>
          <span className="font-hand text-base text-[var(--accent)]">
            {t.categories.eyebrow}
          </span>
          <h1 className="mt-0.5 font-serif text-3xl font-bold tracking-tight text-[var(--ink)] sm:text-4xl">
            {t.categories.title}
          </h1>
          <p className="mt-1.5 max-w-2xl text-sm text-[var(--ink-muted)]">
            {t.categories.subtitle}
          </p>
        </div>

        {!readOnly && (
          <button
            type="button"
            onClick={() => setModalOpen(true)}
            className="inline-flex shrink-0 items-center gap-2 rounded-lg border border-black/15 bg-[var(--accent)] px-4 py-2 text-xs font-semibold text-white shadow-[2px_2px_0_0_var(--shadow-color)] hover:bg-[var(--accent-hover)]"
          >
            <Plus className="h-4 w-4" />
            {t.categories.addCategory}
          </button>
        )}
      </div>

      <div className="grid grid-cols-1 gap-5 sm:grid-cols-2 lg:grid-cols-3">
        {categories.map((cat) => (
          <div
            key={cat.slug}
            className="paper-card paper-card-hover group relative flex flex-col justify-between rounded-xl p-6"
          >
            <div>
              <div className="flex items-start justify-between gap-3">
                <Link
                  href={`/categories/${cat.slug}`}
                  className="flex h-11 w-11 items-center justify-center rounded-xl text-white shadow-xs"
                  style={{ backgroundColor: cat.color }}
                >
                  <CategoryIcon icon={cat.icon} className="h-5 w-5" />
                </Link>

                {!readOnly && cat.postCount === 0 && cat.bookCount === 0 && (
                  <button
                    type="button"
                    onClick={() => handleDelete(cat)}
                    title="Delete empty category"
                    className="rounded-lg p-1.5 text-zinc-400 opacity-0 transition-opacity hover:bg-rose-50 hover:text-rose-600 group-hover:opacity-100 dark:hover:bg-rose-950/40"
                  >
                    <Trash2 className="h-4 w-4" />
                  </button>
                )}
              </div>

              <Link href={`/categories/${cat.slug}`} className="mt-4 block">
                <h2 className="font-serif text-xl font-bold text-[var(--ink)] group-hover:text-[var(--accent)]">
                  {cat.name}
                </h2>
                <p className="mt-1.5 text-sm leading-relaxed text-[var(--ink-muted)]">
                  {cat.description}
                </p>
              </Link>
            </div>

            <div className="mt-6 flex items-center justify-between border-t border-dashed border-[var(--border)] pt-4 text-xs text-[var(--ink-muted)]">
              <div className="flex items-center gap-3">
                <span className="inline-flex items-center gap-1">
                  <FileText className="h-3.5 w-3.5" />
                  {cat.postCount} {t.categories.articlesCount}
                </span>
                <span className="inline-flex items-center gap-1">
                  <BookOpen className="h-3.5 w-3.5" />
                  {cat.bookCount} {t.categories.booksCount}
                </span>
              </div>

              <Link
                href={`/categories/${cat.slug}`}
                className="font-semibold text-[var(--accent)] hover:underline"
              >
                {t.categories.explore}
              </Link>
            </div>
          </div>
        ))}
      </div>

      {modalOpen && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4 backdrop-blur-xs"
          onClick={() => setModalOpen(false)}
        >
          <div
            className="w-full max-w-md overflow-hidden rounded-2xl border border-zinc-200 bg-white shadow-2xl dark:border-zinc-800 dark:bg-[#161922]"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between border-b border-zinc-200 px-5 py-4 dark:border-zinc-800">
              <h2 className="font-serif text-lg font-bold text-zinc-900 dark:text-zinc-100">
                Add Technical Category
              </h2>
              <button
                type="button"
                onClick={() => setModalOpen(false)}
                className="rounded-lg p-1 text-zinc-400 hover:bg-zinc-100 dark:hover:bg-zinc-800"
              >
                <X className="h-5 w-5" />
              </button>
            </div>

            <form onSubmit={handleCreate} className="space-y-4 p-5">
              {error && (
                <div className="rounded-lg border border-rose-200 bg-rose-50 px-3 py-2 text-xs text-rose-700 dark:border-rose-900 dark:bg-rose-950/50 dark:text-rose-300">
                  {error}
                </div>
              )}

              <div>
                <label className="block text-xs font-semibold text-zinc-700 dark:text-zinc-300">
                  Name *
                </label>
                <input
                  type="text"
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  placeholder="e.g., Security, Rust, Kubernetes"
                  className="mt-1.5 w-full rounded-xl border border-zinc-200 bg-white px-3.5 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900"
                  required
                />
              </div>

              <div>
                <label className="block text-xs font-semibold text-zinc-700 dark:text-zinc-300">
                  Description
                </label>
                <textarea
                  rows={2}
                  value={description}
                  onChange={(e) => setDescription(e.target.value)}
                  placeholder="Short description of topics covered…"
                  className="mt-1.5 w-full rounded-xl border border-zinc-200 bg-white px-3.5 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900"
                />
              </div>

              <div>
                <label className="block text-xs font-semibold text-zinc-700 dark:text-zinc-300">
                  Color
                </label>
                <div className="mt-2 flex flex-wrap gap-2">
                  {COLOR_SWATCHES.map((swatch) => (
                    <button
                      key={swatch}
                      type="button"
                      onClick={() => setColor(swatch)}
                      className={`h-6 w-6 rounded-full border-2 ${
                        color === swatch
                          ? "scale-110 border-zinc-900 dark:border-white"
                          : "border-transparent"
                      }`}
                      style={{ backgroundColor: swatch }}
                    />
                  ))}
                </div>
              </div>

              <div>
                <label className="block text-xs font-semibold text-zinc-700 dark:text-zinc-300">
                  Icon
                </label>
                <div className="mt-2 flex flex-wrap gap-2">
                  {ICON_OPTIONS.map((ic) => (
                    <button
                      key={ic}
                      type="button"
                      onClick={() => setIcon(ic)}
                      className={`flex h-8 w-8 items-center justify-center rounded-lg border ${
                        icon === ic
                          ? "border-emerald-600 bg-emerald-50 text-emerald-700 dark:bg-emerald-950 dark:text-emerald-300"
                          : "border-zinc-200 text-zinc-500 hover:bg-zinc-100 dark:border-zinc-700 dark:hover:bg-zinc-800"
                      }`}
                    >
                      <CategoryIcon icon={ic} className="h-4 w-4" />
                    </button>
                  ))}
                </div>
              </div>

              <div className="flex justify-end gap-2 border-t border-zinc-200 pt-4 dark:border-zinc-800">
                <button
                  type="button"
                  onClick={() => setModalOpen(false)}
                  className="rounded-xl border border-zinc-200 px-4 py-2 text-xs font-medium text-zinc-600 hover:bg-zinc-100 dark:border-zinc-700 dark:text-zinc-300"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={submitting}
                  className="rounded-xl bg-emerald-600 px-4 py-2 text-xs font-semibold text-white hover:bg-emerald-700 disabled:opacity-50"
                >
                  {submitting ? "Adding…" : "Add Category"}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </main>
  );
}

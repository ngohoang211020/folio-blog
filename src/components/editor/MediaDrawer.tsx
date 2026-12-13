"use client";

import React, { useEffect, useRef, useState } from "react";
import { FileText, Film, Image as ImageIcon, Plus, UploadCloud, X } from "lucide-react";
import type { MediaItem, MediaType } from "@/lib/types";

interface MediaDrawerProps {
  open: boolean;
  onClose: () => void;
  onInsert: (markdownSnippet: string) => void;
  readOnly: boolean;
}

export function MediaDrawer({
  open,
  onClose,
  onInsert,
  readOnly,
}: MediaDrawerProps) {
  const inputRef = useRef<HTMLInputElement>(null);
  const [items, setItems] = useState<MediaItem[]>([]);
  const [loading, setLoading] = useState(false);
  const [filter, setFilter] = useState<"all" | MediaType>("all");
  const [uploading, setUploading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!open) return;
    let active = true;
    setLoading(true);
    fetch("/api/media")
      .then((res) => res.json())
      .then((data: { items?: MediaItem[] }) => {
        if (active) setItems(data.items ?? []);
      })
      .catch(() => {})
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, [open]);

  if (!open) return null;

  const filtered =
    filter === "all" ? items : items.filter((item) => item.type === filter);

  const handleUpload = async (files: FileList | null) => {
    if (!files || files.length === 0 || readOnly) return;
    setUploading(true);
    setError(null);
    try {
      const fd = new FormData();
      fd.append("file", files[0]);
      const res = await fetch("/api/upload", { method: "POST", body: fd });
      const data = (await res.json()) as MediaItem & { error?: string };
      if (!res.ok) {
        throw new Error(data.error || "Upload failed");
      }
      setItems((prev) => [data, ...prev]);
      onInsert(data.markdownSnippet);
      onClose();
    } catch (err) {
      setError(err instanceof Error ? err.message : "Upload failed");
    } finally {
      setUploading(false);
      if (inputRef.current) inputRef.current.value = "";
    }
  };

  return (
    <div
      className="fixed inset-0 z-50 flex justify-end bg-black/50 backdrop-blur-xs"
      onClick={onClose}
    >
      <div
        className="flex h-full w-full max-w-md flex-col border-l border-zinc-200 bg-white shadow-2xl dark:border-zinc-800 dark:bg-[#161922]"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-center justify-between border-b border-zinc-200 px-5 py-4 dark:border-zinc-800">
          <h2 className="font-serif text-lg font-bold text-zinc-900 dark:text-zinc-100">
            Media &amp; PDF Vault
          </h2>
          <button
            type="button"
            onClick={onClose}
            className="rounded-lg p-1 text-zinc-400 hover:bg-zinc-100 dark:hover:bg-zinc-800"
          >
            <X className="h-5 w-5" />
          </button>
        </div>

        {!readOnly && (
          <div className="border-b border-zinc-200 p-4 dark:border-zinc-800">
            <button
              type="button"
              onClick={() => inputRef.current?.click()}
              disabled={uploading}
              className="flex w-full items-center justify-center gap-2 rounded-xl border border-dashed border-emerald-500/60 bg-emerald-50/60 px-4 py-3 text-xs font-semibold text-emerald-800 hover:bg-emerald-100/70 dark:bg-emerald-950/30 dark:text-emerald-300"
            >
              <UploadCloud className="h-4 w-4" />
              {uploading
                ? "Uploading & inserting…"
                : "Upload Image, Video, or PDF & Insert"}
            </button>
            <input
              ref={inputRef}
              type="file"
              accept="image/*,video/*,.pdf"
              onChange={(e) => void handleUpload(e.target.files)}
              className="hidden"
            />
            {error && <p className="mt-2 text-xs text-rose-600">{error}</p>}
          </div>
        )}

        <div className="flex items-center gap-1.5 border-b border-zinc-200 px-4 py-2.5 dark:border-zinc-800">
          {(["all", "image", "video", "pdf"] as const).map((t) => (
            <button
              key={t}
              type="button"
              onClick={() => setFilter(t)}
              className={`rounded-full px-3 py-1 text-xs font-medium capitalize ${
                filter === t
                  ? "bg-zinc-900 text-white dark:bg-zinc-100 dark:text-zinc-900"
                  : "bg-zinc-100 text-zinc-600 dark:bg-zinc-800 dark:text-zinc-400"
              }`}
            >
              {t}
            </button>
          ))}
        </div>

        <div className="flex-1 overflow-y-auto p-4">
          {loading ? (
            <p className="py-10 text-center text-xs text-zinc-400">Loading media…</p>
          ) : filtered.length === 0 ? (
            <p className="py-10 text-center text-xs text-zinc-400">
              No uploaded media yet.
            </p>
          ) : (
            <div className="space-y-2.5">
              {filtered.map((item) => (
                <button
                  key={item.relPath}
                  type="button"
                  onClick={() => {
                    onInsert(item.markdownSnippet);
                    onClose();
                  }}
                  className="flex w-full items-center gap-3 rounded-xl border border-zinc-200 bg-zinc-50/70 p-2.5 text-left transition-colors hover:border-emerald-500 hover:bg-white dark:border-zinc-800 dark:bg-zinc-900/60 dark:hover:bg-zinc-900"
                >
                  <div className="flex h-12 w-12 shrink-0 items-center justify-center overflow-hidden rounded-lg bg-zinc-200/70 dark:bg-zinc-800">
                    {item.type === "image" ? (
                      <img
                        src={item.url}
                        alt={item.title || item.filename}
                        className="h-full w-full object-cover"
                      />
                    ) : item.type === "video" ? (
                      <Film className="h-5 w-5 text-indigo-600 dark:text-indigo-400" />
                    ) : (
                      <FileText className="h-5 w-5 text-rose-600 dark:text-rose-400" />
                    )}
                  </div>
                  <div className="min-w-0 flex-1">
                    <p className="truncate text-xs font-semibold text-zinc-900 dark:text-zinc-100">
                      {item.title || item.filename}
                    </p>
                    <p className="truncate text-[0.6875rem] text-zinc-500 dark:text-zinc-400">
                      <span className="inline-flex items-center gap-1">
                        {item.type === "image" && <ImageIcon className="h-3 w-3" />}
                        {item.type.toUpperCase()}
                      </span>
                      {" · "}
                      Click to insert
                    </p>
                  </div>
                  <Plus className="h-4 w-4 shrink-0 text-emerald-600" />
                </button>
              ))}
            </div>
          )}
        </div>
      </div>
    </div>
  );
}

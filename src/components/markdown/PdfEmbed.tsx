"use client";

import React, { useState } from "react";
import Link from "next/link";
import { BookOpen, Download, ExternalLink, Eye, EyeOff, FileText } from "lucide-react";

interface PdfEmbedProps {
  src: string;
  title?: string;
}

export function isPdfUrl(url: string): boolean {
  return /\.pdf(\?.*)?$/i.test(url) || url.startsWith("/api/media/documents/");
}

export function PdfEmbed({ src, title }: PdfEmbedProps) {
  const [expanded, setExpanded] = useState(false);
  const label = title || decodeURIComponent(src.split("/").pop() || "Document.pdf");
  const isLocalDoc = src.startsWith("/api/media/documents/");
  const docFilename = isLocalDoc
    ? decodeURIComponent(src.replace("/api/media/documents/", "").split("?")[0])
    : null;

  return (
    <div className="not-prose my-6 overflow-hidden rounded-xl border border-zinc-200 bg-white shadow-2xs dark:border-zinc-800 dark:bg-[#141821]">
      <div className="flex flex-wrap items-center justify-between gap-3 px-4 py-3.5">
        <div className="flex min-w-0 items-center gap-3">
          <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-lg bg-rose-50 text-rose-600 dark:bg-rose-950/50 dark:text-rose-400">
            <FileText className="h-5 w-5" />
          </div>
          <div className="min-w-0">
            <p className="truncate text-sm font-semibold text-zinc-900 dark:text-zinc-100">
              {label}
            </p>
            <p className="text-xs text-zinc-500 dark:text-zinc-400">PDF Reference Document</p>
          </div>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          {docFilename && (
            <Link
              href={`/library/read/${encodeURIComponent(docFilename)}`}
              className="inline-flex items-center gap-1.5 rounded-lg bg-emerald-600 px-3 py-1.5 text-xs font-semibold text-white transition-colors hover:bg-emerald-700"
            >
              <BookOpen className="h-3.5 w-3.5" />
              Book / Comic Reader
            </Link>
          )}
          <button
            type="button"
            onClick={() => setExpanded((v) => !v)}
            className="inline-flex items-center gap-1.5 rounded-lg border border-zinc-200 bg-zinc-50 px-3 py-1.5 text-xs font-medium text-zinc-700 transition-colors hover:bg-zinc-100 dark:border-zinc-700 dark:bg-zinc-800 dark:text-zinc-200 dark:hover:bg-zinc-700"
          >
            {expanded ? <EyeOff className="h-3.5 w-3.5" /> : <Eye className="h-3.5 w-3.5" />}
            {expanded ? "Hide Reader" : "Read Inline"}
          </button>
          <a
            href={src}
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex items-center gap-1 rounded-lg border border-zinc-200 px-2.5 py-1.5 text-xs font-medium text-zinc-600 hover:bg-zinc-100 dark:border-zinc-700 dark:text-zinc-300 dark:hover:bg-zinc-800"
            title="Open in new tab"
          >
            <ExternalLink className="h-3.5 w-3.5" />
          </a>
          <a
            href={src}
            download
            className="inline-flex items-center gap-1 rounded-lg border border-zinc-200 px-2.5 py-1.5 text-xs font-medium text-zinc-600 hover:bg-zinc-100 dark:border-zinc-700 dark:text-zinc-300 dark:hover:bg-zinc-800"
            title="Download PDF"
          >
            <Download className="h-3.5 w-3.5" />
          </a>
        </div>
      </div>

      {expanded && (
        <div className="border-t border-zinc-200 bg-zinc-100 dark:border-zinc-800 dark:bg-zinc-950">
          <iframe
            src={`${src}#view=FitH`}
            title={label}
            className="h-[620px] w-full"
          />
        </div>
      )}
    </div>
  );
}

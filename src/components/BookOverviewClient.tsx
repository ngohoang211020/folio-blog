"use client";

import React, { useState } from "react";
import Link from "next/link";
import { Plus, Settings2 } from "lucide-react";
import type { BookWithChapters, Category } from "@/lib/types";
import { BookManagerDrawer } from "./BookManagerDrawer";

interface BookOverviewActionsProps {
  book: BookWithChapters;
  categories: Category[];
  readOnly: boolean;
}

export function BookOverviewActions({
  book,
  categories,
  readOnly,
}: BookOverviewActionsProps) {
  const [managerOpen, setManagerOpen] = useState(false);

  if (readOnly) return null;

  return (
    <>
      <div className="flex flex-wrap items-center gap-2.5">
        <Link
          href={`/books/${book.slug}/write`}
          className="inline-flex items-center gap-1.5 rounded-full bg-white px-4 py-2 text-xs font-semibold text-zinc-900 shadow-xs transition-colors hover:bg-zinc-100"
        >
          <Plus className="h-3.5 w-3.5" />
          Add Chapter
        </Link>
        <button
          type="button"
          onClick={() => setManagerOpen(true)}
          className="inline-flex items-center gap-1.5 rounded-full border border-white/30 bg-black/20 px-4 py-2 text-xs font-semibold text-white backdrop-blur-xs hover:bg-black/35"
        >
          <Settings2 className="h-3.5 w-3.5" />
          Manage Book
        </button>
      </div>

      <BookManagerDrawer
        open={managerOpen}
        onClose={() => setManagerOpen(false)}
        book={book}
        categories={categories}
      />
    </>
  );
}

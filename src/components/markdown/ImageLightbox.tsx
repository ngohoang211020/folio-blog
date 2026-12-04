"use client";

import React, { useEffect, useState } from "react";
import { Maximize2, X } from "lucide-react";

interface ImageLightboxProps {
  src: string;
  alt?: string;
}

export function ImageLightbox({ src, alt }: ImageLightboxProps) {
  const [open, setOpen] = useState(false);

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") setOpen(false);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open]);

  return (
    <>
      <figure className="not-prose my-6">
        <div
          onClick={() => setOpen(true)}
          className="group relative cursor-zoom-in overflow-hidden rounded-xl border border-zinc-200 bg-white shadow-2xs dark:border-zinc-800 dark:bg-zinc-900"
        >
          <img
            src={src}
            alt={alt || "Article visual"}
            loading="lazy"
            className="mx-auto max-h-[560px] w-auto object-contain transition-transform duration-200 group-hover:scale-[1.01]"
          />
          <span className="pointer-events-none absolute right-3 top-3 rounded-lg bg-black/60 p-1.5 text-white opacity-0 transition-opacity group-hover:opacity-100">
            <Maximize2 className="h-3.5 w-3.5" />
          </span>
        </div>
        {alt && (
          <figcaption className="mt-2 text-center text-xs text-zinc-500 dark:text-zinc-400">
            {alt}
          </figcaption>
        )}
      </figure>

      {open && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/85 p-4 backdrop-blur-xs"
          onClick={() => setOpen(false)}
        >
          <button
            type="button"
            onClick={() => setOpen(false)}
            aria-label="Close image preview"
            className="absolute right-4 top-4 rounded-full bg-white/10 p-2 text-white hover:bg-white/20"
          >
            <X className="h-5 w-5" />
          </button>
          <div className="max-h-[90vh] max-w-[92vw]" onClick={(e) => e.stopPropagation()}>
            <img
              src={src}
              alt={alt || "Preview"}
              className="max-h-[84vh] max-w-full rounded-lg object-contain shadow-2xl"
            />
            {alt && (
              <p className="mt-3 text-center text-sm text-zinc-300">{alt}</p>
            )}
          </div>
        </div>
      )}
    </>
  );
}

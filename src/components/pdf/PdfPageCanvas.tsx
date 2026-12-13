"use client";

import React, { useEffect, useRef, useState } from "react";
import type { PDFDocumentProxy, RenderTask } from "pdfjs-dist";

export type PdfFilterMode = "original" | "sepia" | "night";

interface PdfPageCanvasProps {
  pdfDoc: PDFDocumentProxy;
  pageNumber: number;
  widthPx: number;
  filterMode: PdfFilterMode;
  defaultAspectRatio?: number;
  lazy?: boolean;
  showPageBadge?: boolean;
  onVisible?: (pageNumber: number) => void;
}

export function PdfPageCanvas({
  pdfDoc,
  pageNumber,
  widthPx,
  filterMode,
  defaultAspectRatio = 1.414,
  lazy = false,
  showPageBadge = false,
  onVisible,
}: PdfPageCanvasProps) {
  const containerRef = useRef<HTMLDivElement>(null);
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const renderTaskRef = useRef<RenderTask | null>(null);

  const [inRenderWindow, setInRenderWindow] = useState(!lazy);
  const [aspectRatio, setAspectRatio] = useState(defaultAspectRatio);
  const [rendered, setRendered] = useState(false);

  // Lazy mount/unmount observer so 500+ page books scroll smoothly in Web-Comic mode
  useEffect(() => {
    if (!lazy) {
      setInRenderWindow(true);
      return;
    }
    const el = containerRef.current;
    if (!el) return;

    const observer = new IntersectionObserver(
      (entries) => {
        const isNear = entries.some((entry) => entry.isIntersecting);
        setInRenderWindow(isNear);
      },
      { rootMargin: "900px 0px" }
    );
    observer.observe(el);
    return () => observer.disconnect();
  }, [lazy]);

  // Active reading page tracker for continuous scroll mode
  useEffect(() => {
    if (!onVisible) return;
    const el = containerRef.current;
    if (!el) return;

    const observer = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (entry.isIntersecting) {
            onVisible(pageNumber);
            break;
          }
        }
      },
      { rootMargin: "-35% 0px -45% 0px", threshold: 0.05 }
    );
    observer.observe(el);
    return () => observer.disconnect();
  }, [onVisible, pageNumber]);

  // Render PDF page to HiDPI canvas
  useEffect(() => {
    if (!inRenderWindow || widthPx <= 0) {
      setRendered(false);
      return;
    }

    let cancelled = false;

    async function renderPage() {
      try {
        const page = await pdfDoc.getPage(pageNumber);
        if (cancelled) return;

        const baseViewport = page.getViewport({ scale: 1 });
        const ratio = baseViewport.height / baseViewport.width;
        setAspectRatio(ratio);

        const canvas = canvasRef.current;
        if (!canvas) return;

        const dpr = Math.min(window.devicePixelRatio || 1, 2);
        const scale = widthPx / baseViewport.width;
        const viewport = page.getViewport({ scale: scale * dpr });

        canvas.width = Math.floor(viewport.width);
        canvas.height = Math.floor(viewport.height);
        canvas.style.width = `${Math.floor(widthPx)}px`;
        canvas.style.height = `${Math.floor(widthPx * ratio)}px`;

        const ctx = canvas.getContext("2d");
        if (!ctx) return;

        if (renderTaskRef.current) {
          try {
            renderTaskRef.current.cancel();
          } catch {
            // Ignore cancel race
          }
        }

        const task = page.render({
          canvasContext: ctx,
          viewport,
        });
        renderTaskRef.current = task;
        await task.promise;

        if (!cancelled) {
          setRendered(true);
        }
      } catch (err) {
        const name = err instanceof Error ? err.name : "";
        if (name !== "RenderingCancelledException") {
          console.error(`Failed rendering PDF page ${pageNumber}:`, err);
        }
      }
    }

    void renderPage();

    return () => {
      cancelled = true;
      if (renderTaskRef.current) {
        try {
          renderTaskRef.current.cancel();
        } catch {
          // Ignore cancel errors
        }
        renderTaskRef.current = null;
      }
    };
  }, [pdfDoc, pageNumber, widthPx, inRenderWindow]);

  const estimatedHeight = Math.max(120, Math.floor(widthPx * aspectRatio));

  const filterClass =
    filterMode === "sepia"
      ? "sepia-[0.28] brightness-[0.96]"
      : filterMode === "night"
        ? "invert-[0.91] hue-rotate-180 contrast-[0.95]"
        : "";

  return (
    <div
      id={`pdf-page-${pageNumber}`}
      ref={containerRef}
      style={{ width: `${Math.floor(widthPx)}px`, minHeight: `${estimatedHeight}px` }}
      className="relative mx-auto flex items-center justify-center bg-white shadow-sm dark:bg-zinc-900"
    >
      {inRenderWindow ? (
        <canvas
          ref={canvasRef}
          className={`block transition-opacity duration-150 ${
            rendered ? "opacity-100" : "opacity-0"
          } ${filterClass}`}
        />
      ) : null}

      {(!inRenderWindow || !rendered) && (
        <div
          style={{ width: `${Math.floor(widthPx)}px`, height: `${estimatedHeight}px` }}
          className="absolute inset-0 flex items-center justify-center bg-zinc-100 text-xs font-medium text-zinc-400 dark:bg-zinc-900/90 dark:text-zinc-500"
        >
          Page {pageNumber}
        </div>
      )}

      {showPageBadge && (
        <span className="pointer-events-none absolute bottom-2 right-2.5 rounded-full bg-black/55 px-2 py-0.5 font-mono text-[0.625rem] font-medium text-white backdrop-blur-xs">
          {pageNumber}
        </span>
      )}
    </div>
  );
}

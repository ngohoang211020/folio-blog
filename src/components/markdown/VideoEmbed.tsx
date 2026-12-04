"use client";

import React from "react";
import { Film } from "lucide-react";

interface VideoEmbedProps {
  src: string;
  title?: string;
}

export function getExternalVideoEmbedUrl(url: string): string | null {
  try {
    const parsed = new URL(url);
    const host = parsed.hostname.replace(/^www\./, "").toLowerCase();

    if (host === "youtube.com" || host === "m.youtube.com") {
      if (parsed.pathname === "/watch") {
        const id = parsed.searchParams.get("v");
        return id ? `https://www.youtube.com/embed/${id}` : null;
      }
      if (parsed.pathname.startsWith("/shorts/")) {
        const id = parsed.pathname.split("/")[2];
        return id ? `https://www.youtube.com/embed/${id}` : null;
      }
      if (parsed.pathname.startsWith("/embed/")) {
        return url;
      }
    }

    if (host === "youtu.be") {
      const id = parsed.pathname.replace(/^\/+/, "").split("/")[0];
      return id ? `https://www.youtube.com/embed/${id}` : null;
    }

    if (host === "vimeo.com") {
      const id = parsed.pathname.replace(/^\/+/, "").split("/")[0];
      return /^\d+$/.test(id) ? `https://player.vimeo.com/video/${id}` : null;
    }

    return null;
  } catch {
    return null;
  }
}

export function isDirectVideoUrl(url: string): boolean {
  return /\.(mp4|webm|mov|ogg|m4v)(\?.*)?$/i.test(url) || url.startsWith("/api/media/videos/");
}

export function VideoEmbed({ src, title }: VideoEmbedProps) {
  const embedUrl = getExternalVideoEmbedUrl(src);

  return (
    <figure className="not-prose my-6 overflow-hidden rounded-xl border border-zinc-200 bg-white shadow-2xs dark:border-zinc-800 dark:bg-[#141821]">
      <div className="flex items-center gap-2 border-b border-zinc-200/80 bg-zinc-50/80 px-3.5 py-2 text-xs font-medium text-zinc-600 dark:border-zinc-800 dark:bg-[#1a1f2b] dark:text-zinc-300">
        <Film className="h-3.5 w-3.5 text-indigo-600 dark:text-indigo-400" />
        <span className="truncate">{title || "Video Walkthrough"}</span>
      </div>

      {embedUrl ? (
        <div className="aspect-video w-full bg-black">
          <iframe
            src={embedUrl}
            title={title || "Embedded video"}
            className="h-full w-full"
            allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture"
            allowFullScreen
          />
        </div>
      ) : (
        <div className="bg-black">
          <video
            src={src}
            controls
            playsInline
            preload="metadata"
            className="mx-auto max-h-[540px] w-full"
          >
            Your browser does not support HTML5 video playback.
          </video>
        </div>
      )}

      {title && (
        <figcaption className="border-t border-zinc-100 px-4 py-2 text-center text-xs text-zinc-500 dark:border-zinc-800 dark:text-zinc-400">
          {title}
        </figcaption>
      )}
    </figure>
  );
}

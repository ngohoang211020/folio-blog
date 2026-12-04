"use client";

import React, { useEffect, useState } from "react";
import { Check, Copy, Terminal } from "lucide-react";

interface CodeBlockProps {
  code: string;
  language?: string;
}

const LANGUAGE_LABELS: Record<string, string> = {
  js: "JavaScript",
  javascript: "JavaScript",
  ts: "TypeScript",
  typescript: "TypeScript",
  tsx: "TSX",
  jsx: "JSX",
  java: "Java",
  py: "Python",
  python: "Python",
  go: "Go",
  rust: "Rust",
  sql: "SQL",
  bash: "Bash",
  sh: "Shell",
  zsh: "Shell",
  yaml: "YAML",
  yml: "YAML",
  json: "JSON",
  dockerfile: "Dockerfile",
  docker: "Dockerfile",
  cpp: "C++",
  c: "C",
  lua: "Lua",
  css: "CSS",
  html: "HTML",
  xml: "XML",
  md: "Markdown",
  markdown: "Markdown",
  text: "Text",
  plaintext: "Text",
};

export function CodeBlock({ code, language = "text" }: CodeBlockProps) {
  const [highlightedHtml, setHighlightedHtml] = useState<string | null>(null);
  const [copied, setCopied] = useState(false);

  const normalizedLang = (language || "text").toLowerCase().trim();
  const displayLabel = LANGUAGE_LABELS[normalizedLang] ?? normalizedLang.toUpperCase();

  useEffect(() => {
    let active = true;

    async function highlight() {
      try {
        const { codeToHtml } = await import("shiki");
        let html: string;
        try {
          html = await codeToHtml(code, {
            lang: normalizedLang,
            themes: {
              light: "github-light",
              dark: "github-dark-dimmed",
            },
            defaultColor: false,
          });
        } catch {
          html = await codeToHtml(code, {
            lang: "text",
            themes: {
              light: "github-light",
              dark: "github-dark-dimmed",
            },
            defaultColor: false,
          });
        }
        if (active) {
          setHighlightedHtml(html);
        }
      } catch {
        if (active) {
          setHighlightedHtml(null);
        }
      }
    }

    highlight();
    return () => {
      active = false;
    };
  }, [code, normalizedLang]);

  const handleCopy = async () => {
    try {
      await navigator.clipboard.writeText(code);
      setCopied(true);
      setTimeout(() => setCopied(false), 1800);
    } catch {
      // Ignore clipboard failure
    }
  };

  return (
    <div className="not-prose my-6 overflow-hidden rounded-xl border border-zinc-200 bg-[#f8f9fa] shadow-2xs dark:border-zinc-800 dark:bg-[#161b22]">
      <div className="flex items-center justify-between border-b border-zinc-200/80 bg-zinc-100/70 px-4 py-2 dark:border-zinc-800 dark:bg-[#1c212b]">
        <div className="flex items-center gap-2 text-xs font-medium text-zinc-600 dark:text-zinc-400">
          <Terminal className="h-3.5 w-3.5 text-zinc-400" />
          <span>{displayLabel}</span>
        </div>
        <button
          type="button"
          onClick={handleCopy}
          className="inline-flex items-center gap-1.5 rounded-md px-2 py-1 text-xs font-medium text-zinc-600 transition-colors hover:bg-zinc-200/70 hover:text-zinc-900 dark:text-zinc-400 dark:hover:bg-zinc-700/60 dark:hover:text-zinc-100"
        >
          {copied ? (
            <>
              <Check className="h-3.5 w-3.5 text-emerald-600 dark:text-emerald-400" />
              <span className="text-emerald-600 dark:text-emerald-400">Copied</span>
            </>
          ) : (
            <>
              <Copy className="h-3.5 w-3.5" />
              <span>Copy</span>
            </>
          )}
        </button>
      </div>

      <div className="overflow-x-auto p-4">
        {highlightedHtml ? (
          <div dangerouslySetInnerHTML={{ __html: highlightedHtml }} />
        ) : (
          <pre className="m-0 font-mono text-sm leading-relaxed text-zinc-800 dark:text-zinc-200">
            <code>{code}</code>
          </pre>
        )}
      </div>
    </div>
  );
}

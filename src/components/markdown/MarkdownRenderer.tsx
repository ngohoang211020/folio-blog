"use client";

import React from "react";
import ReactMarkdown from "react-markdown";
import type { Components } from "react-markdown";
import remarkGfm from "remark-gfm";
import remarkMath from "remark-math";
import rehypeKatex from "rehype-katex";
import rehypeRaw from "rehype-raw";
import rehypeSlug from "rehype-slug";
import {
  AlertCircle,
  AlertTriangle,
  Info,
  Lightbulb,
  ShieldAlert,
} from "lucide-react";
import { CodeBlock } from "./CodeBlock";
import { ImageLightbox } from "./ImageLightbox";
import { MermaidDiagram } from "./MermaidDiagram";
import { PdfEmbed, isPdfUrl } from "./PdfEmbed";
import {
  VideoEmbed,
  getExternalVideoEmbedUrl,
  isDirectVideoUrl,
} from "./VideoEmbed";

interface HastNode {
  type?: string;
  tagName?: string;
  value?: string;
  properties?: Record<string, unknown>;
  children?: HastNode[];
}

function extractTextFromHast(node: HastNode | undefined): string {
  if (!node) return "";
  if (node.type === "text" && typeof node.value === "string") {
    return node.value;
  }
  if (!Array.isArray(node.children)) return "";
  return node.children.map(extractTextFromHast).join("");
}

type CalloutKind = "NOTE" | "TIP" | "IMPORTANT" | "WARNING" | "CAUTION";

const CALLOUT_STYLES: Record<
  CalloutKind,
  {
    label: string;
    container: string;
    title: string;
    icon: React.ReactNode;
  }
> = {
  NOTE: {
    label: "Note",
    container:
      "border-sky-200 bg-sky-50/70 text-sky-950 dark:border-sky-900/60 dark:bg-sky-950/30 dark:text-sky-100",
    title: "text-sky-700 dark:text-sky-300",
    icon: <Info className="h-4 w-4 shrink-0" />,
  },
  TIP: {
    label: "Tip",
    container:
      "border-emerald-200 bg-emerald-50/70 text-emerald-950 dark:border-emerald-900/60 dark:bg-emerald-950/30 dark:text-emerald-100",
    title: "text-emerald-700 dark:text-emerald-300",
    icon: <Lightbulb className="h-4 w-4 shrink-0" />,
  },
  IMPORTANT: {
    label: "Important",
    container:
      "border-indigo-200 bg-indigo-50/70 text-indigo-950 dark:border-indigo-900/60 dark:bg-indigo-950/30 dark:text-indigo-100",
    title: "text-indigo-700 dark:text-indigo-300",
    icon: <AlertCircle className="h-4 w-4 shrink-0" />,
  },
  WARNING: {
    label: "Warning",
    container:
      "border-amber-200 bg-amber-50/70 text-amber-950 dark:border-amber-900/60 dark:bg-amber-950/30 dark:text-amber-100",
    title: "text-amber-700 dark:text-amber-300",
    icon: <AlertTriangle className="h-4 w-4 shrink-0" />,
  },
  CAUTION: {
    label: "Caution",
    container:
      "border-rose-200 bg-rose-50/70 text-rose-950 dark:border-rose-900/60 dark:bg-rose-950/30 dark:text-rose-100",
    title: "text-rose-700 dark:text-rose-300",
    icon: <ShieldAlert className="h-4 w-4 shrink-0" />,
  },
};

function stripCalloutPrefixFromChildren(
  children: React.ReactNode
): { stripped: boolean; node: React.ReactNode } {
  let done = false;

  function walk(item: React.ReactNode): React.ReactNode {
    if (done || item === null || item === undefined || typeof item === "boolean") {
      return item;
    }
    if (typeof item === "string") {
      const match = item.match(/^\s*\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\]\s*/i);
      if (match) {
        done = true;
        return item.slice(match[0].length);
      }
      return item;
    }
    if (Array.isArray(item)) {
      return item.map((child, i) => (
        <React.Fragment key={i}>{walk(child)}</React.Fragment>
      ));
    }
    if (React.isValidElement<{ children?: React.ReactNode }>(item)) {
      if (item.props && "children" in item.props) {
        return React.cloneElement(item, {
          ...item.props,
          children: walk(item.props.children),
        });
      }
      return item;
    }
    return item;
  }

  const nextNode = walk(children);
  return { stripped: done, node: nextNode };
}

interface MarkdownRendererProps {
  content: string;
  fontMode?: "sans" | "serif";
  textSize?: "base" | "lg";
}

export function MarkdownRenderer({
  content,
  fontMode = "sans",
  textSize = "lg",
}: MarkdownRendererProps) {
  const components: Components = {
    p({ node, children }) {
      const hastNode = node as unknown as HastNode | undefined;
      const hasBlockMedia = hastNode?.children?.some((child) => {
        if (child.type === "element") {
          return (
            child.tagName === "img" ||
            child.tagName === "video" ||
            child.tagName === "iframe" ||
            child.tagName === "figure" ||
            child.tagName === "div"
          );
        }
        return false;
      });

      if (hasBlockMedia) {
        return <div className="my-4">{children}</div>;
      }

      return <p>{children}</p>;
    },

    pre({ node, children }) {
      const hastNode = node as unknown as HastNode | undefined;
      const codeNode = hastNode?.children?.find(
        (c) => c.type === "element" && c.tagName === "code"
      );

      if (codeNode) {
        const classList = Array.isArray(codeNode.properties?.className)
          ? codeNode.properties.className.map(String)
          : [];
        const langClass = classList.find((c) => c.startsWith("language-"));
        const lang = langClass ? langClass.replace(/^language-/, "") : "text";
        const rawCode = extractTextFromHast(codeNode).replace(/\n$/, "");

        if (lang.toLowerCase() === "mermaid") {
          return <MermaidDiagram chart={rawCode} />;
        }

        if (lang === "math" || classList.includes("math-display")) {
          return <pre className="overflow-x-auto">{children}</pre>;
        }

        return <CodeBlock code={rawCode} language={lang} />;
      }

      return (
        <pre className="my-6 overflow-x-auto rounded-xl border border-zinc-200 bg-zinc-50 p-4 font-mono text-sm dark:border-zinc-800 dark:bg-zinc-900">
          {children}
        </pre>
      );
    },

    code({ className, children, ...rest }) {
      if (className && className.includes("language-")) {
        return (
          <code className={className} {...rest}>
            {children}
          </code>
        );
      }
      return (
        <code
          className="rounded-md border border-zinc-200/80 bg-zinc-100/90 px-1.5 py-0.5 font-mono text-[0.85em] font-medium text-zinc-800 dark:border-zinc-700/80 dark:bg-zinc-800/90 dark:text-zinc-200"
          {...rest}
        >
          {children}
        </code>
      );
    },

    img({ src, alt }) {
      const source = typeof src === "string" ? src : "";
      if (!source) return null;

      if (isDirectVideoUrl(source) || getExternalVideoEmbedUrl(source)) {
        return <VideoEmbed src={source} title={alt} />;
      }
      if (isPdfUrl(source)) {
        return <PdfEmbed src={source} title={alt} />;
      }
      return <ImageLightbox src={source} alt={alt} />;
    },

    a({ href, children, ...rest }) {
      const url = href ?? "";
      const isExternal = /^https?:\/\//i.test(url);
      if (isExternal) {
        return (
          <a
            href={url}
            target="_blank"
            rel="noopener noreferrer"
            className="font-medium underline decoration-emerald-500/40 underline-offset-4 hover:decoration-emerald-500"
            {...rest}
          >
            {children}
          </a>
        );
      }
      return (
        <a
          href={url}
          className="font-medium underline decoration-emerald-500/40 underline-offset-4 hover:decoration-emerald-500"
          {...rest}
        >
          {children}
        </a>
      );
    },

    blockquote({ node, children }) {
      const hastNode = node as unknown as HastNode | undefined;
      const rawText = extractTextFromHast(hastNode).trim();
      const match = rawText.match(/^\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\]/i);

      if (match) {
        const kind = match[1].toUpperCase() as CalloutKind;
        const style = CALLOUT_STYLES[kind];
        const cleaned = stripCalloutPrefixFromChildren(children);
        return (
          <div
            className={`not-prose my-6 rounded-xl border px-4 py-3.5 text-sm leading-relaxed ${style.container}`}
          >
            <div className={`mb-1.5 flex items-center gap-2 font-semibold ${style.title}`}>
              {style.icon}
              <span>{style.label}</span>
            </div>
            <div className="[&>p]:my-1 [&>p:first-child]:mt-0 [&>p:last-child]:mb-0">
              {cleaned.node}
            </div>
          </div>
        );
      }

      return (
        <blockquote className="my-6 border-l-3 border-emerald-600 pl-5 italic text-zinc-700 dark:border-emerald-500 dark:text-zinc-300">
          {children}
        </blockquote>
      );
    },

    table({ children }) {
      return (
        <div className="my-6 overflow-x-auto rounded-xl border border-zinc-200 dark:border-zinc-800">
          <table className="m-0 w-full border-collapse text-left text-sm">
            {children}
          </table>
        </div>
      );
    },

    thead({ children }) {
      return (
        <thead className="bg-zinc-100/80 text-xs font-semibold uppercase tracking-wider text-zinc-700 dark:bg-zinc-800/70 dark:text-zinc-300">
          {children}
        </thead>
      );
    },

    th({ children }) {
      return (
        <th className="border-b border-zinc-200 px-4 py-3 dark:border-zinc-800">
          {children}
        </th>
      );
    },

    td({ children }) {
      return (
        <td className="border-b border-zinc-100 px-4 py-3 text-zinc-700 dark:border-zinc-800/70 dark:text-zinc-300">
          {children}
        </td>
      );
    },
  };

  const sizeClass = textSize === "lg" ? "prose-lg" : "prose-base";
  const fontClass = fontMode === "serif" ? "font-serif" : "font-sans";

  return (
    <article
      className={`prose prose-zinc prose-editorial dark:prose-invert max-w-none ${sizeClass} ${fontClass} prose-headings:font-sans prose-headings:font-bold prose-pre:bg-transparent prose-pre:p-0`}
    >
      <ReactMarkdown
        remarkPlugins={[remarkGfm, remarkMath]}
        rehypePlugins={[rehypeRaw, rehypeSlug, rehypeKatex]}
        components={components}
      >
        {content}
      </ReactMarkdown>
    </article>
  );
}

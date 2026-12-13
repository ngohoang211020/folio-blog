"use client";

import React, { useEffect, useImperativeHandle, useRef, useState } from "react";
import type { JavaEditorHandle } from "./codemirror-setup";

export interface JavaEditorRef {
  getValue(): string;
  setValue(value: string): void;
  markErrorLines(lines: number[]): void;
}

/** CodeMirror loads on mount (client only); a plain textarea stands in until it is ready. */
export function JavaEditor({
  initialValue,
  onChange,
  onRun,
  onFocus,
  ref,
}: {
  initialValue: string;
  onChange: (value: string) => void;
  onRun: () => void;
  onFocus?: () => void;
  ref: React.Ref<JavaEditorRef>;
}) {
  const hostRef = useRef<HTMLDivElement>(null);
  const editorRef = useRef<JavaEditorHandle | null>(null);
  const valueRef = useRef(initialValue);
  const callbacks = useRef({ onChange, onRun });
  const [ready, setReady] = useState(false);

  useEffect(() => {
    callbacks.current = { onChange, onRun };
  }, [onChange, onRun]);

  useEffect(() => {
    let cancelled = false;
    import("./codemirror-setup").then(({ createJavaEditor }) => {
      if (cancelled || !hostRef.current) return;
      editorRef.current = createJavaEditor(hostRef.current, valueRef.current, {
        onChange: (v) => {
          valueRef.current = v;
          callbacks.current.onChange(v);
        },
        onRun: () => callbacks.current.onRun(),
      });
      setReady(true);
    });
    return () => {
      cancelled = true;
      editorRef.current?.destroy();
      editorRef.current = null;
    };
  }, []);

  useImperativeHandle(
    ref,
    () => ({
      getValue: () => editorRef.current?.getValue() ?? valueRef.current,
      setValue: (v: string) => {
        valueRef.current = v;
        if (editorRef.current) editorRef.current.setValue(v);
        else callbacks.current.onChange(v);
      },
      markErrorLines: (lines: number[]) => editorRef.current?.markErrorLines(lines),
    }),
    []
  );

  return (
    <div className="relative h-full min-h-[320px]" onFocusCapture={onFocus}>
      <div ref={hostRef} className="h-full" />
      {!ready && (
        <textarea
          defaultValue={initialValue}
          spellCheck={false}
          onChange={(e) => {
            valueRef.current = e.target.value;
            onChange(e.target.value);
          }}
          className="absolute inset-0 h-full w-full resize-none bg-[var(--surface)] p-3 font-mono text-[13.5px] leading-relaxed text-[var(--ink)] outline-none"
        />
      )}
    </div>
  );
}

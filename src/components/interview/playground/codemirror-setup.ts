/**
 * CodeMirror 6 Java editor. Client only: imported dynamically from JavaEditor and stubbed in
 * the Worker's ssr/rsc builds (vite.config.ts), so CodeMirror never reaches the server bundle.
 */
import { basicSetup } from "codemirror";
import { java } from "@codemirror/lang-java";
import { indentUnit } from "@codemirror/language";
import { EditorState, StateEffect, StateField } from "@codemirror/state";
import { Decoration, type DecorationSet, EditorView, keymap } from "@codemirror/view";
import { indentWithTab } from "@codemirror/commands";

export interface JavaEditorHandle {
  getValue(): string;
  setValue(value: string): void;
  /** Highlights 1-based line numbers (compile errors); empty clears. */
  markErrorLines(lines: number[]): void;
  focus(): void;
  destroy(): void;
}

const setErrors = StateEffect.define<number[]>();
const errorLine = Decoration.line({ class: "cm-folio-error-line" });

const errorField = StateField.define<DecorationSet>({
  create: () => Decoration.none,
  update(deco, tr) {
    deco = deco.map(tr.changes);
    for (const e of tr.effects) {
      if (e.is(setErrors)) {
        const ranges = e.value
          .filter((n) => n >= 1 && n <= tr.state.doc.lines)
          .sort((a, b) => a - b)
          .map((n) => errorLine.range(tr.state.doc.line(n).from));
        deco = Decoration.set(ranges, true);
      }
    }
    if (tr.docChanged) deco = Decoration.none;
    return deco;
  },
  provide: (f) => EditorView.decorations.from(f),
});

const theme = EditorView.theme({
  "&": {
    fontSize: "13.5px",
    backgroundColor: "var(--surface)",
    color: "var(--ink)",
    height: "100%",
  },
  ".cm-scroller": {
    fontFamily: "ui-monospace, SFMono-Regular, Menlo, Consolas, monospace",
    lineHeight: "1.55",
  },
  ".cm-gutters": {
    backgroundColor: "var(--surface-soft)",
    color: "var(--ink-muted)",
    borderRight: "1px solid var(--border)",
  },
  ".cm-activeLine": { backgroundColor: "color-mix(in srgb, var(--accent) 6%, transparent)" },
  ".cm-activeLineGutter": { backgroundColor: "color-mix(in srgb, var(--accent) 12%, transparent)" },
  "&.cm-focused": { outline: "none" },
  ".cm-cursor": { borderLeftColor: "var(--ink)" },
  ".cm-folio-error-line": { backgroundColor: "rgba(244, 63, 94, 0.14)" },
  ".cm-selectionBackground, &.cm-focused .cm-selectionBackground": {
    backgroundColor: "color-mix(in srgb, var(--accent) 22%, transparent) !important",
  },
});

export function createJavaEditor(
  parent: HTMLElement,
  initial: string,
  opts: { onChange?: (value: string) => void; onRun?: () => void }
): JavaEditorHandle {
  const view = new EditorView({
    parent,
    state: EditorState.create({
      doc: initial,
      extensions: [
        basicSetup,
        java(),
        indentUnit.of("    "),
        EditorState.tabSize.of(4),
        keymap.of([
          {
            key: "Mod-Enter",
            run: () => {
              opts.onRun?.();
              return true;
            },
          },
          indentWithTab,
        ]),
        errorField,
        theme,
        EditorView.updateListener.of((u) => {
          if (u.docChanged) opts.onChange?.(u.state.doc.toString());
        }),
      ],
    }),
  });
  return {
    getValue: () => view.state.doc.toString(),
    setValue: (value) =>
      view.dispatch({ changes: { from: 0, to: view.state.doc.length, insert: value } }),
    markErrorLines: (lines) => view.dispatch({ effects: setErrors.of(lines) }),
    focus: () => view.focus(),
    destroy: () => view.destroy(),
  };
}

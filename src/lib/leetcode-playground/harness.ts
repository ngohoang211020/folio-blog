/**
 * Builds the Java sources for one playground run: the user's file plus a generated `Main`
 * that runs every test case in its own thread (with a time limit), captures stdout, compares
 * results and prints one machine-readable line per case:
 *
 *   @@FOLIO@@{"i":0,"status":"pass","ms":0.4,"actual":"[0,1]","expected":"[0,1]","stdout":""}
 *
 * The generated harness is plain Java 8 so it compiles on any javac (the browser runs Java 21).
 * Runtime imports are not allowed in this file (see types.ts).
 */
import type { PlaygroundCase, PlaygroundSpec } from "./types";

export const RESULT_PREFIX = "@@FOLIO@@";
export const DONE_MARKER = "@@FOLIO_DONE@@";
export const DEFAULT_TIMEOUT_MS = 3000;

/** Prepended on line 1 of the user's file so line numbers in compiler errors stay unchanged. */
export const AUTO_IMPORTS =
  "import java.util.*; import java.util.concurrent.*; import java.util.concurrent.atomic.*; " +
  "import java.util.concurrent.locks.*; import java.util.function.*; import java.util.stream.*; ";

export type CaseStatus = "pass" | "fail" | "error" | "timeout" | "skipped" | "badspec";

export interface CaseResult {
  i: number;
  status: CaseStatus;
  ms?: number;
  actual?: string;
  expected?: string;
  stdout?: string;
  error?: string;
}

export interface JavaSource {
  /** File name only, e.g. `Solution.java`. */
  name: string;
  content: string;
}

function stripComments(code: string): string {
  return code.replace(/\/\*[\s\S]*?\*\//g, "").replace(/\/\/.*$/gm, "");
}

/** Prepares the user's file: removes `package`, adds the standard imports on line 1. */
export function prepareUserSource(code: string): string {
  const noPackage = code.replace(/^\s*package\s+[\w.]+\s*;/m, (m) => " ".repeat(m.length));
  return AUTO_IMPORTS + noPackage;
}

const LIST_NODE = `class ListNode {
    int val; ListNode next;
    ListNode() {}
    ListNode(int val) { this.val = val; }
    ListNode(int val, ListNode next) { this.val = val; this.next = next; }
}`;

const TREE_NODE = `class TreeNode {
    int val; TreeNode left; TreeNode right;
    TreeNode() {}
    TreeNode(int val) { this.val = val; }
    TreeNode(int val, TreeNode left, TreeNode right) { this.val = val; this.left = left; this.right = right; }
}`;

const HELPERS = `final class H {
    private H() {}
    static ListNode list(int... v) {
        ListNode d = new ListNode(0), c = d;
        for (int x : v) { c.next = new ListNode(x); c = c.next; }
        return d.next;
    }
    static ListNode[] lists(int[]... vs) {
        ListNode[] r = new ListNode[vs.length];
        for (int i = 0; i < vs.length; i++) r[i] = list(vs[i]);
        return r;
    }
    static TreeNode tree(Integer... v) {
        if (v.length == 0 || v[0] == null) return null;
        TreeNode root = new TreeNode(v[0]);
        ArrayDeque<TreeNode> q = new ArrayDeque<TreeNode>();
        q.add(root);
        int i = 1;
        while (!q.isEmpty() && i < v.length) {
            TreeNode n = q.poll();
            if (i < v.length && v[i] != null) { n.left = new TreeNode(v[i]); q.add(n.left); }
            i++;
            if (i < v.length && v[i] != null) { n.right = new TreeNode(v[i]); q.add(n.right); }
            i++;
        }
        return root;
    }
    static int[] ints(int... v) { return v; }
    static char[][] grid(String... rows) {
        char[][] g = new char[rows.length][];
        for (int i = 0; i < rows.length; i++) g[i] = rows[i].toCharArray();
        return g;
    }
    @SafeVarargs
    static <T> List<T> listOf(T... v) { return new ArrayList<T>(Arrays.asList(v)); }

    static String num(double d) {
        if (d == Math.rint(d) && !Double.isInfinite(d) && Math.abs(d) < 1e15) return String.valueOf((long) d) + ".0";
        String s = String.format(java.util.Locale.US, "%.5f", d);
        s = s.replaceAll("0+$", "");
        return s.endsWith(".") ? s + "0" : s;
    }
    static String canon(Object o) {
        if (o == null) return "null";
        if (o instanceof String) return "\\"" + o + "\\"";
        if (o instanceof Character) return "\\"" + o + "\\"";
        if (o instanceof Double || o instanceof Float) return num(((Number) o).doubleValue());
        if (o instanceof ListNode) {
            StringBuilder sb = new StringBuilder("[");
            ListNode c = (ListNode) o; int n = 0;
            while (c != null) {
                if (n > 0) sb.append(',');
                if (++n > 10000) { sb.append("...cycle?"); break; }
                sb.append(c.val); c = c.next;
            }
            return sb.append(']').toString();
        }
        if (o instanceof TreeNode) {
            List<String> out = new ArrayList<String>();
            ArrayDeque<TreeNode> q = new ArrayDeque<TreeNode>();
            List<TreeNode> level = new ArrayList<TreeNode>();
            level.add((TreeNode) o);
            int guard = 0;
            while (!level.isEmpty() && guard++ < 10000) {
                List<TreeNode> next = new ArrayList<TreeNode>();
                for (TreeNode t : level) {
                    if (t == null) { out.add("null"); continue; }
                    out.add(String.valueOf(t.val));
                    next.add(t.left); next.add(t.right);
                }
                boolean any = false;
                for (TreeNode t : next) if (t != null) { any = true; break; }
                level = any ? next : new ArrayList<TreeNode>();
            }
            int end = out.size();
            while (end > 0 && out.get(end - 1).equals("null")) end--;
            return "[" + join(out.subList(0, end)) + "]";
        }
        if (o.getClass().isArray()) {
            int len = java.lang.reflect.Array.getLength(o);
            List<String> parts = new ArrayList<String>();
            for (int i = 0; i < len; i++) parts.add(canon(java.lang.reflect.Array.get(o, i)));
            return "[" + join(parts) + "]";
        }
        if (o instanceof Map) {
            List<String> parts = new ArrayList<String>();
            for (Object e : ((Map<?, ?>) o).entrySet()) {
                Map.Entry<?, ?> en = (Map.Entry<?, ?>) e;
                parts.add(canon(en.getKey()) + ":" + canon(en.getValue()));
            }
            Collections.sort(parts);
            return "{" + join(parts) + "}";
        }
        if (o instanceof Iterable) {
            List<String> parts = new ArrayList<String>();
            for (Object x : (Iterable<?>) o) parts.add(canon(x));
            return "[" + join(parts) + "]";
        }
        return String.valueOf(o);
    }
    static List<Object> elements(Object o) {
        List<Object> r = new ArrayList<Object>();
        if (o == null) return r;
        if (o.getClass().isArray()) {
            int len = java.lang.reflect.Array.getLength(o);
            for (int i = 0; i < len; i++) r.add(java.lang.reflect.Array.get(o, i));
        } else if (o instanceof Iterable) {
            for (Object x : (Iterable<?>) o) r.add(x);
        } else r.add(o);
        return r;
    }
    static String canonSorted(Object o, boolean deep) {
        if (o == null) return "null";
        List<String> parts = new ArrayList<String>();
        for (Object x : elements(o)) parts.add(deep && x != null && (x.getClass().isArray() || x instanceof Iterable) ? canonSorted(x, false) : canon(x));
        Collections.sort(parts);
        return "[" + join(parts) + "]";
    }
    static boolean same(Object actual, Object expected, String mode) {
        if ("double".equals(mode)) {
            if (actual instanceof Number && expected instanceof Number)
                return Math.abs(((Number) actual).doubleValue() - ((Number) expected).doubleValue()) <= 1e-5;
            return canon(actual).equals(canon(expected));
        }
        if ("unordered".equals(mode)) return canonSorted(actual, false).equals(canonSorted(expected, false));
        if ("unorderedDeep".equals(mode)) return canonSorted(actual, true).equals(canonSorted(expected, true));
        return canon(actual).equals(canon(expected));
    }
    static String join(List<String> parts) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < parts.size(); i++) { if (i > 0) sb.append(','); sb.append(parts.get(i)); }
        return sb.toString();
    }
    static String clip(String s, int max) {
        if (s == null) return null;
        return s.length() > max ? s.substring(0, max) + "..." : s;
    }
    static String json(String s) {
        if (s == null) return "null";
        StringBuilder sb = new StringBuilder("\\"");
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            switch (c) {
                case '"': sb.append("\\\\\\""); break;
                case '\\\\': sb.append("\\\\\\\\"); break;
                case '\\n': sb.append("\\\\n"); break;
                case '\\r': sb.append("\\\\r"); break;
                case '\\t': sb.append("\\\\t"); break;
                default:
                    if (c < 0x20) sb.append(String.format("\\\\u%04x", (int) c));
                    else sb.append(c);
            }
        }
        return sb.append('"').toString();
    }
    static String describe(Throwable t) {
        StringBuilder sb = new StringBuilder(t.toString());
        int shown = 0;
        for (StackTraceElement e : t.getStackTrace()) {
            String cls = e.getClassName();
            if (cls.startsWith("java.") || cls.startsWith("sun.") || cls.startsWith("jdk.")
                || cls.equals("H") || cls.startsWith("Main")) continue;
            sb.append("\\n    at ").append(e.toString());
            if (++shown >= 6) break;
        }
        return sb.toString();
    }
}`;

function javaString(s: string): string {
  return JSON.stringify(s); // JSON string escapes are valid Java string escapes for our content
}

function caseBlock(c: PlaygroundCase, i: number): string {
  const mode = c.compare ?? "exact";
  const timeout = c.timeoutMs ?? DEFAULT_TIMEOUT_MS;
  return `        cases.add(new Case(${i}, ${javaString(mode)}, ${timeout}L,
            new Body() { public Object run() throws Throwable {
${c.run
  .split("\n")
  .map((l) => "                " + l)
  .join("\n")}
            } },
            new Body() { public Object run() throws Throwable { return ${c.expected}; } }));`;
}

function buildMain(spec: PlaygroundSpec, userCode: string): string {
  const user = stripComments(userCode);
  const parts: string[] = [
    AUTO_IMPORTS.replace(/; /g, ";\n"),
    "import java.io.*;",
    "",
  ];
  if (!/\bclass\s+ListNode\b/.test(user)) parts.push(LIST_NODE, "");
  if (!/\bclass\s+TreeNode\b/.test(user)) parts.push(TREE_NODE, "");
  parts.push(HELPERS, "");
  parts.push(`public class Main {
    interface Body { Object run() throws Throwable; }
    static final class Case {
        final int i; final String mode; final long timeout; final Body body; final Body expected;
        Case(int i, String mode, long timeout, Body body, Body expected) {
            this.i = i; this.mode = mode; this.timeout = timeout; this.body = body; this.expected = expected;
        }
    }
    static final PrintStream OUT = System.out;

    static void emit(int i, String status, double ms, String actual, String expected, String stdout, String error) {
        StringBuilder sb = new StringBuilder(${javaString(RESULT_PREFIX)});
        sb.append("{\\"i\\":").append(i)
          .append(",\\"status\\":").append(H.json(status))
          .append(",\\"ms\\":").append(String.format(java.util.Locale.US, "%.2f", ms))
          .append(",\\"actual\\":").append(H.json(H.clip(actual, 2000)))
          .append(",\\"expected\\":").append(H.json(H.clip(expected, 2000)))
          .append(",\\"stdout\\":").append(H.json(H.clip(stdout, 2000)))
          .append(",\\"error\\":").append(H.json(H.clip(error, 2000)))
          .append('}');
        OUT.println(sb.toString());
        OUT.flush();
    }

    public static void main(String[] args) throws Exception {
        final List<Case> cases = new ArrayList<Case>();
${spec.cases.map(caseBlock).join("\n")}
        for (int k = 0; k < cases.size(); k++) {
            final Case c = cases.get(k);
            Object expected;
            try {
                expected = c.expected.run();
            } catch (Throwable t) {
                emit(c.i, "badspec", 0, null, null, null, H.describe(t));
                continue;
            }
            final Object[] result = new Object[1];
            final Throwable[] failure = new Throwable[1];
            final ByteArrayOutputStream buf = new ByteArrayOutputStream();
            final PrintStream capture = new PrintStream(buf, true);
            Thread worker = new Thread(new Runnable() {
                public void run() {
                    try { result[0] = c.body.run(); } catch (Throwable t) { failure[0] = t; }
                }
            }, "case-" + c.i);
            worker.setDaemon(true);
            System.setOut(capture);
            long t0 = System.nanoTime();
            worker.start();
            worker.join(c.timeout);
            double ms = (System.nanoTime() - t0) / 1e6;
            System.setOut(OUT);
            capture.flush();
            String stdout = buf.toString();
            if (worker.isAlive()) {
                emit(c.i, "timeout", ms, null, H.canon(expected), stdout,
                    "Time limit exceeded (" + c.timeout + " ms). Infinite loop or too slow?");
                for (int r = k + 1; r < cases.size(); r++) emit(cases.get(r).i, "skipped", 0, null, null, null, null);
                OUT.println(${javaString(DONE_MARKER)});
                OUT.flush();
                return; // the stuck worker is a daemon thread; no System.exit (it would stop the in-browser JVM)
            }
            if (failure[0] != null) {
                emit(c.i, "error", ms, null, H.canon(expected), stdout, H.describe(failure[0]));
                continue;
            }
            String actualStr;
            boolean ok;
            try {
                actualStr = H.canon(result[0]);
                ok = H.same(result[0], expected, c.mode);
            } catch (Throwable t) {
                emit(c.i, "error", ms, null, H.canon(expected), stdout, H.describe(t));
                continue;
            }
            emit(c.i, ok ? "pass" : "fail", ms, actualStr, H.canon(expected), stdout, null);
        }
        OUT.println(${javaString(DONE_MARKER)});
        OUT.flush();
    }
}`);
  return parts.join("\n");
}

/** Returns the two source files to compile; the entry point is always `Main`. */
export function buildSources(spec: PlaygroundSpec, userCode: string): JavaSource[] {
  return [
    { name: `${spec.className}.java`, content: prepareUserSource(userCode) },
    { name: "Main.java", content: buildMain(spec, userCode) },
  ];
}

/** Parses program output into per-case results (ignores any other lines). */
export function parseResults(output: string): { results: CaseResult[]; done: boolean } {
  const results: CaseResult[] = [];
  for (const line of output.split(/\r?\n/)) {
    const at = line.indexOf(RESULT_PREFIX);
    if (at < 0) continue;
    try {
      const r = JSON.parse(line.slice(at + RESULT_PREFIX.length)) as Record<string, unknown>;
      const clean: CaseResult = { i: Number(r.i), status: r.status as CaseStatus };
      if (typeof r.ms === "number") clean.ms = r.ms;
      for (const k of ["actual", "expected", "stdout", "error"] as const) {
        if (typeof r[k] === "string") clean[k] = r[k] as string;
      }
      results.push(clean);
    } catch {
      // partial line, ignore
    }
  }
  return { results, done: output.includes(DONE_MARKER) };
}

export interface CompileError {
  file: string;
  line: number;
  message: string;
}

/** Extracts `File.java:12: error: message` diagnostics from javac output. */
export function parseCompileErrors(log: string): CompileError[] {
  const out: CompileError[] = [];
  const re = /([\w$]+\.java):(\d+): error: (.*)/g;
  let m: RegExpExecArray | null;
  while ((m = re.exec(log))) out.push({ file: m[1], line: Number(m[2]), message: m[3] });
  return out;
}

/** Hides the auto-imports prepended to line 1 from javac's source echo (and shifts its caret line). */
export function cleanCompileLog(log: string): string {
  const lines = log.split("\n");
  for (let i = 0; i < lines.length; i++) {
    if (!lines[i].startsWith(AUTO_IMPORTS)) continue;
    lines[i] = lines[i].slice(AUTO_IMPORTS.length);
    const caret = lines[i + 1];
    if (caret !== undefined && /^\s*\^\s*$/.test(caret) && caret.indexOf("^") >= AUTO_IMPORTS.length) {
      lines[i + 1] = caret.slice(AUTO_IMPORTS.length);
    }
  }
  return lines.join("\n");
}

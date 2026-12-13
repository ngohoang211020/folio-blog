"use client";

/**
 * In-browser Java via CheerpJ (a JVM in WebAssembly, https://cheerpj.com), modelled on Leaning
 * Tech's own BrowserCode playground (github.com/leaningtech/browsercode, Apache-2.0):
 *  - the runtime is loaded lazily from the CheerpJ CDN on first use, so it adds nothing to the
 *    app bundle or the Worker;
 *  - Java 21: javac ships inside the runtime, so no compiler jar has to be hosted;
 *  - sources go to CheerpJ's IndexedDB-backed /files/ through Java's own java.nio (library mode);
 *  - stdout/stderr are captured by hooking ConInodeOps.writeAsync.
 * CheerpJ is free under its Community licence for personal, non-commercial sites loaded from the
 * CDN, with a "Built with CheerpJ" credit (shown under the playground).
 */
import type { JavaSource } from "@/lib/leetcode-playground/harness";

export const JAVA_VERSION = 21;
const LOADER_URL = "https://cjrtnc.leaningtech.com/5.0/loader.js";
const ROOT = "/files/folio-playground";

type JavaBoolean = number;
type JavaArray<T> = { readonly length: number; readonly [index: number]: T };
type JavaFile = {
  isDirectory(): Promise<JavaBoolean>;
  listFiles(): Promise<JavaArray<JavaFile> | null>;
  mkdirs(): Promise<JavaBoolean>;
  delete(): Promise<JavaBoolean>;
};
type JavaLibrary = {
  java: {
    io: { File: Promise<new (path: string) => Promise<JavaFile>> };
    nio: {
      file: {
        Paths: Promise<{ get(first: string, more: string[]): Promise<object> }>;
        Files: Promise<{ write(path: object, bytes: Int8Array, options: never[]): Promise<object> }>;
      };
    };
  };
};
type ConCallback = (bytes: number) => void;
type CheerpjGlobals = {
  cheerpjInit(options: Record<string, unknown>): Promise<void>;
  cheerpjRunMain(className: string, classPath: string, ...args: string[]): Promise<number>;
  cheerpjRunLibrary(classPath: string): Promise<JavaLibrary>;
  ConInodeOps?: {
    writeAsync: (
      fileData: object,
      fileOffset: number,
      buf: Uint8Array | Int8Array,
      off: number,
      len: number,
      cb: ConCallback
    ) => void;
    readAsync: (
      fileData: object,
      fileOffset: number,
      buf: Uint8Array | Int8Array,
      off: number,
      len: number,
      flags: number,
      cb: ConCallback
    ) => void;
  };
};

const cj = () => globalThis as unknown as CheerpjGlobals;

let loading: Promise<void> | null = null;
let library: Promise<JavaLibrary> | null = null;
let queue: Promise<unknown> = Promise.resolve();
let runs = 0;
/** Where console output currently goes; swapped per javac / program run. */
let sink: ((text: string) => void) | null = null;
const decoders = new WeakMap<object, TextDecoder>();
const encoder = new TextEncoder();

function loadScript(src: string): Promise<void> {
  return new Promise((resolve, reject) => {
    const el = document.createElement("script");
    el.src = src;
    el.async = true;
    el.onload = () => resolve();
    el.onerror = () =>
      reject(new Error("Could not load the Java runtime (CheerpJ CDN). Check your connection or ad blocker."));
    document.head.appendChild(el);
  });
}

function attachConsole() {
  const ops = cj().ConInodeOps;
  if (!ops) return;
  ops.writeAsync = (fileData, _offset, buf, off, len, cb) => {
    let decoder = decoders.get(fileData);
    if (!decoder) decoders.set(fileData, (decoder = new TextDecoder()));
    const text = decoder.decode(new Uint8Array(buf.buffer, buf.byteOffset + off, len), { stream: true });
    sink?.(text);
    cb(len);
  };
  // no stdin: every read sees end of input
  ops.readAsync = (_fd, _offset, _buf, _off, _len, _flags, cb) => cb(0);
}

function javaLibrary(): Promise<JavaLibrary> {
  library ??= cj()
    .cheerpjRunLibrary("")
    .catch((err: unknown) => {
      library = null;
      throw err;
    });
  return library;
}

async function mkdirs(dir: string) {
  const File = await (await javaLibrary()).java.io.File;
  await (await new File(dir)).mkdirs();
}

async function removeTree(path: string) {
  const File = await (await javaLibrary()).java.io.File;
  const remove = async (file: JavaFile): Promise<void> => {
    if (await file.isDirectory()) {
      const children = await file.listFiles();
      for (let i = 0; i < (children?.length ?? 0); i++) await remove(children![i]);
    }
    await file.delete();
  };
  await remove(await new File(path));
}

async function writeFiles(files: { path: string; content: string }[]) {
  const nio = (await javaLibrary()).java.nio.file;
  const paths = await nio.Paths;
  const nioFiles = await nio.Files;
  for (const dir of new Set(files.map((f) => f.path.slice(0, f.path.lastIndexOf("/"))))) await mkdirs(dir);
  for (const f of files) {
    const bytes = encoder.encode(f.content);
    await nioFiles.write(
      await paths.get(f.path, []),
      new Int8Array(bytes.buffer, bytes.byteOffset, bytes.byteLength),
      []
    );
  }
}

async function javac(args: string[]): Promise<{ code: number; log: string }> {
  let log = "";
  sink = (t) => (log += t);
  try {
    const code = await cj().cheerpjRunMain("com.sun.tools.javac.Main", "", ...args);
    return { code, log };
  } finally {
    sink = null;
  }
}

/** Loads CheerpJ once per page and compiles a tiny class: the first javac is much slower than later ones. */
export function initJava(): Promise<void> {
  loading ??= (async () => {
    await loadScript(LOADER_URL);
    await cj().cheerpjInit({ version: JAVA_VERSION, status: "none" });
    attachConsole();
    try {
      await removeTree(ROOT); // drop earlier sessions' builds
    } catch {
      // leftovers only cost storage
    }
    const dir = `${ROOT}/warm-up`;
    await writeFiles([{ path: `${dir}/Warm.java`, content: "class Warm {}\n" }]);
    await mkdirs(`${dir}/classes`);
    await javac(["-d", `${dir}/classes`, `${dir}/Warm.java`]);
  })().catch((err) => {
    loading = null;
    throw err;
  });
  return loading;
}

export type JavaPhase = "loading" | "compiling" | "running";

export interface JavaRunOutput {
  compiled: boolean;
  /** javac output (errors/warnings) */
  compileLog: string;
  /** program stdout/stderr */
  output: string;
  exitCode: number | null;
}

/**
 * Compiles the sources and runs `Main`. Runs are serialised; each uses a fresh directory, so
 * classes from an earlier run are never picked up.
 */
export function compileAndRun(
  sources: JavaSource[],
  onPhase?: (phase: JavaPhase) => void
): Promise<JavaRunOutput> {
  const task = async (): Promise<JavaRunOutput> => {
    onPhase?.("loading");
    await initJava();
    const dir = `${ROOT}/run-${++runs}-${Date.now().toString(36)}`;
    const out = `${dir}/classes`;
    await writeFiles(sources.map((s) => ({ path: `${dir}/src/${s.name}`, content: s.content })));
    await mkdirs(out);

    onPhase?.("compiling");
    const { code, log } = await javac([
      "-d",
      out,
      "-nowarn",
      "-encoding",
      "UTF-8",
      ...sources.map((s) => `${dir}/src/${s.name}`),
    ]);
    const compileLog = log.replaceAll(`${dir}/src/`, "");
    if (code !== 0) return { compiled: false, compileLog, output: "", exitCode: code };

    onPhase?.("running");
    let output = "";
    sink = (t) => (output += t);
    try {
      const exitCode = await cj().cheerpjRunMain("Main", out);
      return { compiled: true, compileLog, output, exitCode };
    } finally {
      sink = null;
    }
  };
  const next = queue.then(task, task);
  queue = next.catch(() => undefined);
  return next;
}

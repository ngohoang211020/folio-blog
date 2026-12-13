#!/usr/bin/env node
/**
 * Verifies every LeetCode playground spec with a local JDK:
 *  - the reference solution compiles with `--release 21` (the in-browser runtime) and passes every case,
 *  - the starter code compiles.
 * Usage: node scripts/check-playground.mjs [slug-substring...]
 * Needs Node >= 22.18 (type stripping) and javac/java on PATH.
 */
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { pathToFileURL } from "node:url";

const root = path.resolve(path.dirname(new URL(import.meta.url).pathname), "..");
const dir = path.join(root, "src/lib/leetcode-playground");
const { buildSources, parseResults, parseCompileErrors } = await import(
  pathToFileURL(path.join(dir, "harness.ts")).href
);

const filters = process.argv.slice(2);
const files = fs
  .readdirSync(path.join(dir, "problems"))
  .filter((f) => f.endsWith(".ts") && (!filters.length || filters.some((x) => f.includes(x))));

function compileAndRun(spec, code, run) {
  const tmp0 = fs.mkdtempSync(path.join(os.tmpdir(), "lcpg-"));
  try {
    return compileAndRunIn(tmp0, spec, code, run);
  } finally {
    fs.rmSync(tmp0, { recursive: true, force: true });
  }
}

function compileAndRunIn(tmp, spec, code, run) {
  const srcs = buildSources(spec, code);
  for (const s of srcs) fs.writeFileSync(path.join(tmp, s.name), s.content);
  const out = path.join(tmp, "out");
  fs.mkdirSync(out);
  try {
    execFileSync(
      "javac",
      ["--release", "21", "-nowarn", "-encoding", "UTF-8", "-d", out, ...srcs.map((s) => path.join(tmp, s.name))],
      { stdio: "pipe" }
    );
  } catch (e) {
    const log = String(e.stderr || e.stdout || e);
    return { compileError: log, errors: parseCompileErrors(log) };
  }
  if (!run) return {};
  const stdout = execFileSync("java", ["-cp", out, "Main"], {
    stdio: ["ignore", "pipe", "pipe"],
    timeout: 60000,
  }).toString();
  return parseResults(stdout);
}

let failed = 0;
for (const f of files) {
  const mod = await import(pathToFileURL(path.join(dir, "problems", f)).href);
  const spec = mod.default ?? Object.values(mod)[0];
  const problems = [];
  if (!spec.cases?.length || spec.cases.length < 5) problems.push(`only ${spec.cases?.length ?? 0} cases (want >= 5)`);
  if (!spec.walkthrough?.length || spec.walkthrough.length < 5) problems.push("walkthrough needs >= 5 steps");
  const ref = compileAndRun(spec, spec.solution, true);
  if (ref.compileError) problems.push("solution does not compile:\n" + ref.compileError);
  else {
    if (!ref.done) problems.push("harness did not finish");
    if (ref.results.length !== spec.cases.length) problems.push(`got ${ref.results.length}/${spec.cases.length} results`);
    for (const r of ref.results) {
      if (r.status !== "pass")
        problems.push(`case ${r.i} ${r.status}: actual=${r.actual} expected=${r.expected} ${r.error ?? ""}`);
    }
  }
  const st = compileAndRun(spec, spec.starter, false);
  if (st.compileError) problems.push("starter does not compile:\n" + st.compileError);
  if (problems.length) {
    failed++;
    console.log(`✗ ${spec.slug} (${f})\n  - ` + problems.join("\n  - "));
  } else {
    console.log(`✓ ${spec.slug}: ${spec.cases.length} cases, ${spec.walkthrough.length} steps`);
  }
}
if (failed) {
  console.log(`\n${failed} spec(s) failed`);
  process.exit(1);
}

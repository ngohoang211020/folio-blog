export interface D1PreparedStatement {
  bind(...values: unknown[]): D1PreparedStatement;
  first<T = Record<string, unknown>>(colName?: string): Promise<T | null>;
  run(): Promise<{ success: boolean; meta?: Record<string, unknown> }>;
  all<T = Record<string, unknown>>(): Promise<{ results: T[]; success: boolean }>;
}

export interface D1Database {
  prepare(query: string): D1PreparedStatement;
  batch<T = unknown>(statements: D1PreparedStatement[]): Promise<T[]>;
}

interface CfEnv {
  DB?: D1Database;
  FOLIO_AUTH_SECRET?: string;
  [key: string]: unknown;
}

const CF_WORKERS_SPECIFIER = "cloudflare:workers";

export function isCloudflareRuntime(): boolean {
  return (
    typeof navigator !== "undefined" &&
    navigator.userAgent === "Cloudflare-Workers"
  );
}

export async function getCfEnv(): Promise<CfEnv | null> {
  try {
    const mod = (await import(
      /* webpackIgnore: true */ /* @vite-ignore */ CF_WORKERS_SPECIFIER
    )) as { env?: CfEnv };
    return mod?.env ?? null;
  } catch {
    return null;
  }
}

export async function getD1(): Promise<D1Database | null> {
  const env = await getCfEnv();
  return env?.DB ?? null;
}

export async function getCfEnvVar(name: string): Promise<string | undefined> {
  const env = await getCfEnv();
  const val = env?.[name];
  if (typeof val === "string" && val.trim()) {
    return val.trim();
  }
  const procVal = process.env[name];
  return typeof procVal === "string" && procVal.trim() ? procVal.trim() : undefined;
}

import { createHmac, randomBytes, scryptSync, timingSafeEqual } from "node:crypto";
import fs from "node:fs";
import fsp from "node:fs/promises";
import path from "node:path";
import { cookies } from "next/headers";
import type { NextRequest } from "next/server";
import { getCfEnvVar, getD1 } from "./cf-env";
import { OWNER_USERNAMES } from "./site-config";
import { CONTENT_DIR, ReadOnlyModeError, ValidationError, isReadOnlyMode } from "./content-fs";
import {
  DEFAULT_READER_PREFERENCES,
  sanitizePreferences,
} from "./reader-themes";
import type {
  AccountProfile,
  ReaderPreferences,
  ReadingProgressEntry,
} from "./types";

export const ACCOUNTS_DIR = path.join(CONTENT_DIR, "accounts");
export const USERS_FILE = path.join(ACCOUNTS_DIR, "users.json");
export const SECRET_FILE = path.join(ACCOUNTS_DIR, ".auth-secret");
export const SESSION_COOKIE_NAME = "folio_session";

const SESSION_TTL_SECONDS = 60 * 60 * 24 * 30; // 30 days
const MAX_PROGRESS_ENTRIES = 2000;

interface StoredUser {
  id: string;
  username: string;
  displayName: string;
  passwordHash: string;
  salt: string;
  createdAt: string;
  preferences: ReaderPreferences;
  progress: Record<string, ReadingProgressEntry>;
}

interface UsersStore {
  users: StoredUser[];
}

let cachedAuthSecret: string | null = null;
let writeChain: Promise<unknown> = Promise.resolve();

function enqueueMutation<T>(fn: () => Promise<T>): Promise<T> {
  const next = writeChain.then(fn, fn);
  writeChain = next.then(
    () => undefined,
    () => undefined
  );
  return next;
}

function assertWritableAccounts(): void {
  if (isReadOnlyMode()) {
    throw new ReadOnlyModeError(
      "Account writes are disabled in read-only mode."
    );
  }
}

async function getAuthSecret(): Promise<string> {
  const envSecret = await getCfEnvVar("FOLIO_AUTH_SECRET");
  if (envSecret && envSecret.length >= 16) {
    return envSecret;
  }
  if (cachedAuthSecret) {
    return cachedAuthSecret;
  }

  const db = await getD1();
  if (db) {
    const row = await db
      .prepare("SELECT value FROM app_meta WHERE key = 'auth_secret'")
      .first<{ value: string }>();
    if (row?.value && row.value.length >= 32) {
      cachedAuthSecret = row.value;
      return row.value;
    }
    const generated = randomBytes(32).toString("hex");
    await db
      .prepare("INSERT OR IGNORE INTO app_meta (key, value) VALUES ('auth_secret', ?)")
      .bind(generated)
      .run();
    const persisted = await db
      .prepare("SELECT value FROM app_meta WHERE key = 'auth_secret'")
      .first<{ value: string }>();
    const finalSecret = persisted?.value || generated;
    cachedAuthSecret = finalSecret;
    return finalSecret;
  }

  try {
    if (fs.existsSync(SECRET_FILE)) {
      const existing = (await fsp.readFile(SECRET_FILE, "utf8")).trim();
      if (existing.length >= 32) {
        cachedAuthSecret = existing;
        return existing;
      }
    }
  } catch {
    // Fall through to generation
  }

  const generated = randomBytes(32).toString("hex");
  if (!isReadOnlyMode()) {
    await fsp.mkdir(ACCOUNTS_DIR, { recursive: true });
    await fsp.writeFile(SECRET_FILE, generated, { encoding: "utf8", mode: 0o600 });
  }
  cachedAuthSecret = generated;
  return generated;
}

function hashPassword(password: string, salt?: string): { hash: string; salt: string } {
  const usedSalt = salt ?? randomBytes(16).toString("hex");
  const hash = scryptSync(password, usedSalt, 64).toString("hex");
  return { hash, salt: usedSalt };
}

function verifyPassword(password: string, salt: string, expectedHash: string): boolean {
  const derived = scryptSync(password, salt, 64);
  const expected = Buffer.from(expectedHash, "hex");
  if (derived.length !== expected.length) return false;
  return timingSafeEqual(derived, expected);
}

export async function createSessionToken(userId: string): Promise<string> {
  const secret = await getAuthSecret();
  const payload = {
    uid: userId,
    exp: Math.floor(Date.now() / 1000) + SESSION_TTL_SECONDS,
  };
  const payloadB64 = Buffer.from(JSON.stringify(payload), "utf8").toString("base64url");
  const sigB64 = createHmac("sha256", secret).update(payloadB64).digest("base64url");
  return `${payloadB64}.${sigB64}`;
}

export async function verifySessionToken(token: string | undefined): Promise<string | null> {
  if (!token) return null;
  const dotIdx = token.indexOf(".");
  if (dotIdx <= 0) return null;

  const payloadB64 = token.slice(0, dotIdx);
  const sigB64 = token.slice(dotIdx + 1);
  if (!payloadB64 || !sigB64) return null;

  const secret = await getAuthSecret();
  const expectedSig = createHmac("sha256", secret).update(payloadB64).digest();
  let providedSig: Buffer;
  try {
    providedSig = Buffer.from(sigB64, "base64url");
  } catch {
    return null;
  }

  if (providedSig.length !== expectedSig.length || !timingSafeEqual(providedSig, expectedSig)) {
    return null;
  }

  try {
    const parsed = JSON.parse(Buffer.from(payloadB64, "base64url").toString("utf8")) as {
      uid?: string;
      exp?: number;
    };
    if (
      typeof parsed.uid !== "string" ||
      !parsed.uid ||
      typeof parsed.exp !== "number" ||
      parsed.exp < Math.floor(Date.now() / 1000)
    ) {
      return null;
    }
    return parsed.uid;
  } catch {
    return null;
  }
}

async function readUsersStore(): Promise<UsersStore> {
  const db = await getD1();
  if (db) {
    const { results } = await db
      .prepare(
        "SELECT id, username, display_name, password_hash, salt, created_at, preferences_json, progress_json FROM users"
      )
      .all<{
        id: string;
        username: string;
        display_name: string;
        password_hash: string;
        salt: string;
        created_at: string;
        preferences_json: string;
        progress_json: string;
      }>();
    return {
      users: results.map((r) => {
        let preferences = DEFAULT_READER_PREFERENCES;
        let progress: Record<string, ReadingProgressEntry> = {};
        try {
          preferences = sanitizePreferences(JSON.parse(r.preferences_json));
        } catch {
          // keep default
        }
        try {
          progress = JSON.parse(r.progress_json) as Record<string, ReadingProgressEntry>;
        } catch {
          // keep empty
        }
        return {
          id: r.id,
          username: r.username,
          displayName: r.display_name,
          passwordHash: r.password_hash,
          salt: r.salt,
          createdAt: r.created_at,
          preferences,
          progress,
        };
      }),
    };
  }

  if (!fs.existsSync(USERS_FILE)) {
    return { users: [] };
  }
  try {
    const raw = await fsp.readFile(USERS_FILE, "utf8");
    const parsed = JSON.parse(raw) as Partial<UsersStore>;
    if (!Array.isArray(parsed.users)) {
      return { users: [] };
    }
    return { users: parsed.users };
  } catch {
    return { users: [] };
  }
}

async function writeUsersStore(store: UsersStore): Promise<void> {
  const db = await getD1();
  if (db) {
    if (store.users.length === 0) return;
    const stmts = store.users.map((u) =>
      db
        .prepare(
          `INSERT INTO users (id, username, display_name, password_hash, salt, created_at, preferences_json, progress_json)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?)
           ON CONFLICT(id) DO UPDATE SET
             username=excluded.username,
             display_name=excluded.display_name,
             password_hash=excluded.password_hash,
             salt=excluded.salt,
             preferences_json=excluded.preferences_json,
             progress_json=excluded.progress_json`
        )
        .bind(
          u.id,
          u.username,
          u.displayName,
          u.passwordHash,
          u.salt,
          u.createdAt,
          JSON.stringify(u.preferences),
          JSON.stringify(u.progress ?? {})
        )
    );
    await db.batch(stmts);
    return;
  }

  assertWritableAccounts();
  await fsp.mkdir(ACCOUNTS_DIR, { recursive: true });
  const tmpFile = path.join(ACCOUNTS_DIR, `users.tmp.${process.pid}.${Date.now()}.json`);
  await fsp.writeFile(tmpFile, JSON.stringify(store, null, 2), { encoding: "utf8", mode: 0o600 });
  await fsp.rename(tmpFile, USERS_FILE);
}

function toPublicProfile(user: StoredUser): AccountProfile {
  return {
    id: user.id,
    username: user.username,
    displayName: user.displayName,
    createdAt: user.createdAt,
    preferences: sanitizePreferences(user.preferences),
    progress: user.progress ?? {},
  };
}

export async function registerUser(input: {
  username: string;
  password: string;
  displayName?: string;
}): Promise<AccountProfile> {
  const rawUsername = input.username?.trim() ?? "";
  if (!/^[a-z0-9][a-z0-9._-]{2,31}$/i.test(rawUsername)) {
    throw new ValidationError(
      "Username must be 3–32 characters (letters, numbers, ., _, -)."
    );
  }
  const password = input.password ?? "";
  if (password.length < 6) {
    throw new ValidationError("Password must be at least 6 characters.");
  }

  const normalizedUsername = rawUsername.toLowerCase();
  const displayName = input.displayName?.trim().slice(0, 64) || rawUsername;

  return enqueueMutation(async () => {
    const store = await readUsersStore();
    if (store.users.some((u) => u.username.toLowerCase() === normalizedUsername)) {
      throw new ValidationError("Username is already taken.");
    }

    const { hash, salt } = hashPassword(password);
    const created: StoredUser = {
      id: `usr_${randomBytes(10).toString("hex")}`,
      username: normalizedUsername,
      displayName,
      passwordHash: hash,
      salt,
      createdAt: new Date().toISOString(),
      preferences: { ...DEFAULT_READER_PREFERENCES },
      progress: {},
    };

    store.users.push(created);
    await writeUsersStore(store);
    return toPublicProfile(created);
  });
}

export async function authenticateUser(input: {
  username: string;
  password: string;
}): Promise<AccountProfile> {
  const normalizedUsername = input.username?.trim().toLowerCase() ?? "";
  const password = input.password ?? "";
  if (!normalizedUsername || !password) {
    throw new ValidationError("Username and password are required.");
  }

  const store = await readUsersStore();
  const matched = store.users.find(
    (u) => u.username.toLowerCase() === normalizedUsername
  );

  if (!matched || !verifyPassword(password, matched.salt, matched.passwordHash)) {
    throw new ValidationError("Invalid username or password.");
  }

  return toPublicProfile(matched);
}

export async function getAccountBySessionToken(
  token: string | undefined
): Promise<AccountProfile | null> {
  const uid = await verifySessionToken(token);
  if (!uid) return null;

  const store = await readUsersStore();
  const matched = store.users.find((u) => u.id === uid);
  return matched ? toPublicProfile(matched) : null;
}

export async function getCurrentAccount(): Promise<AccountProfile | null> {
  try {
    const cookieStore = await cookies();
    const token = cookieStore.get(SESSION_COOKIE_NAME)?.value;
    return await getAccountBySessionToken(token);
  } catch {
    return null;
  }
}

export async function updateAccountPreferences(
  userId: string,
  patch: Partial<ReaderPreferences>
): Promise<ReaderPreferences> {
  return enqueueMutation(async () => {
    const store = await readUsersStore();
    const idx = store.users.findIndex((u) => u.id === userId);
    if (idx === -1) {
      throw new ValidationError("Account not found.");
    }

    const nextPrefs = sanitizePreferences(patch, sanitizePreferences(store.users[idx].preferences));
    store.users[idx] = {
      ...store.users[idx],
      preferences: nextPrefs,
    };
    await writeUsersStore(store);
    return nextPrefs;
  });
}

export interface UpsertProgressInput {
  key: string;
  type: "post" | "chapter";
  slug: string;
  bookSlug?: string;
  progress?: number;
  completed?: boolean;
  manualStatus?: "read" | "unread";
}

function assertValidProgressKey(key: string): void {
  if (
    !key ||
    key.length > 200 ||
    (!key.startsWith("post:") && !key.startsWith("chapter:")) ||
    key.includes("..")
  ) {
    throw new ValidationError(`Invalid progress key: "${key}"`);
  }
}

export async function upsertAccountProgress(
  userId: string,
  input: UpsertProgressInput
): Promise<{ entry: ReadingProgressEntry; progress: Record<string, ReadingProgressEntry> }> {
  assertValidProgressKey(input.key);
  const cleanSlug = input.slug?.trim();
  if (!cleanSlug || cleanSlug.length > 160) {
    throw new ValidationError("Valid content slug is required.");
  }

  return enqueueMutation(async () => {
    const store = await readUsersStore();
    const idx = store.users.findIndex((u) => u.id === userId);
    if (idx === -1) {
      throw new ValidationError("Account not found.");
    }

    const now = new Date().toISOString();
    const existingMap = { ...(store.users[idx].progress ?? {}) };
    const prev = existingMap[input.key];
    const type = input.type === "chapter" ? "chapter" : "post";

    let nextEntry: ReadingProgressEntry;

    if (input.manualStatus === "unread") {
      nextEntry = {
        key: input.key,
        type,
        slug: cleanSlug,
        bookSlug: input.bookSlug?.trim() || prev?.bookSlug,
        progress: 0,
        completed: false,
        manualStatus: "unread",
        lastReadAt: now,
      };
    } else if (input.manualStatus === "read" || input.completed === true) {
      nextEntry = {
        key: input.key,
        type,
        slug: cleanSlug,
        bookSlug: input.bookSlug?.trim() || prev?.bookSlug,
        progress: 100,
        completed: true,
        manualStatus: "read",
        lastReadAt: now,
        completedAt: prev?.completedAt ?? now,
      };
    } else {
      const clampedProgress =
        typeof input.progress === "number" && Number.isFinite(input.progress)
          ? Math.min(100, Math.max(0, Math.round(input.progress)))
          : prev?.progress ?? 0;

      if (prev?.manualStatus === "unread") {
        // Respect explicit manual "unread" until the reader explicitly marks read or re-opens at end
        nextEntry = {
          key: input.key,
          type,
          slug: cleanSlug,
          bookSlug: input.bookSlug?.trim() || prev.bookSlug,
          progress: prev.progress,
          completed: false,
          manualStatus: "unread",
          lastReadAt: now,
        };
      } else {
        const mergedProgress = Math.max(prev?.progress ?? 0, clampedProgress);
        const completed = Boolean(prev?.completed) || mergedProgress >= 85;
        nextEntry = {
          key: input.key,
          type,
          slug: cleanSlug,
          bookSlug: input.bookSlug?.trim() || prev?.bookSlug,
          progress: completed ? Math.max(85, mergedProgress) : mergedProgress,
          completed,
          manualStatus: prev?.manualStatus,
          lastReadAt: now,
          completedAt: completed ? prev?.completedAt ?? now : undefined,
        };
      }
    }

    existingMap[input.key] = nextEntry;

    // Trim oldest entries only if store exceeds MAX_PROGRESS_ENTRIES
    const entries = Object.entries(existingMap);
    if (entries.length > MAX_PROGRESS_ENTRIES) {
      entries.sort(
        (a, b) => new Date(b[1].lastReadAt).getTime() - new Date(a[1].lastReadAt).getTime()
      );
      store.users[idx] = {
        ...store.users[idx],
        progress: Object.fromEntries(entries.slice(0, MAX_PROGRESS_ENTRIES)),
      };
    } else {
      store.users[idx] = {
        ...store.users[idx],
        progress: existingMap,
      };
    }

    await writeUsersStore(store);
    return {
      entry: nextEntry,
      progress: store.users[idx].progress,
    };
  });
}

export function buildSessionCookieOptions(request: NextRequest, clear = false) {
  const isHttps =
    request.nextUrl.protocol === "https:" ||
    request.headers.get("x-forwarded-proto") === "https";

  return {
    name: SESSION_COOKIE_NAME,
    httpOnly: true,
    sameSite: "lax" as const,
    path: "/",
    maxAge: clear ? 0 : SESSION_TTL_SECONDS,
    secure: isHttps,
  };
}

/**
 * Site owner check for admin-only actions and owner-only features (Radar).
 * Registration is open, so "logged in" is not enough. Owners are the usernames
 * in FOLIO_ADMIN_USERNAMES (comma-separated) or, when unset, OWNER_USERNAMES
 * from site-config ("hoangngo").
 */
export async function isAdminAccount(account: AccountProfile | null): Promise<boolean> {
  if (!account) return false;
  const configured = (await getCfEnvVar("FOLIO_ADMIN_USERNAMES")) ?? "";
  const fromEnv = configured
    .split(",")
    .map((u) => u.trim().toLowerCase())
    .filter(Boolean);
  const admins = fromEnv.length > 0 ? fromEnv : OWNER_USERNAMES;
  return admins.includes(account.username.toLowerCase());
}

export async function isCurrentUserAdmin(): Promise<boolean> {
  return isAdminAccount(await getCurrentAccount());
}

/** Public profile plus the owner flag, for /api/auth responses. */
export async function withAdminFlag(
  account: AccountProfile
): Promise<AccountProfile & { isAdmin: boolean }> {
  return { ...account, isAdmin: await isAdminAccount(account) };
}

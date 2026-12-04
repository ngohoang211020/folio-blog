"use client";

import React, {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useRef,
  useState,
} from "react";
import { BookMarked, Lock, User, X } from "lucide-react";
import type {
  AccountProfile,
  ReaderPreferences,
  ReadingProgressEntry,
} from "@/lib/types";
import { useTheme } from "./ThemeProvider";
import { useLocale } from "./LocaleProvider";

interface ProgressActionInput {
  key: string;
  type: "post" | "chapter";
  slug: string;
  bookSlug?: string;
}

interface ScrollProgressInput extends ProgressActionInput {
  progress: number;
}

interface AccountContextValue {
  user: AccountProfile | null;
  loading: boolean;
  openAuthModal: (mode?: "login" | "register") => void;
  logout: () => Promise<void>;
  getProgress: (key: string) => ReadingProgressEntry | undefined;
  recordScrollProgress: (input: ScrollProgressInput) => Promise<void>;
  toggleReadStatus: (
    input: ProgressActionInput,
    nextStatus?: "read" | "unread"
  ) => Promise<void>;
}

const AccountContext = createContext<AccountContextValue>({
  user: null,
  loading: true,
  openAuthModal: () => {},
  logout: async () => {},
  getProgress: () => undefined,
  recordScrollProgress: async () => {},
  toggleReadStatus: async () => {},
});

export function AccountProvider({ children }: { children: React.ReactNode }) {
  const { preferences, dirtyVersion, hydrateAccountPreferences } = useTheme();
  const { t } = useLocale();

  const [user, setUser] = useState<AccountProfile | null>(null);
  const [loading, setLoading] = useState(true);
  const [modalOpen, setModalOpen] = useState(false);
  const [authMode, setAuthMode] = useState<"login" | "register">("login");
  const [username, setUsername] = useState("");
  const [displayName, setDisplayName] = useState("");
  const [password, setPassword] = useState("");
  const [authError, setAuthError] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);

  const lastSyncedDirtyRef = useRef(0);
  const dirtyVersionRef = useRef(dirtyVersion);
  dirtyVersionRef.current = dirtyVersion;

  useEffect(() => {
    let active = true;
    fetch("/api/auth/me", { credentials: "same-origin", cache: "no-store" })
      .then((res) => (res.ok ? res.json() : { user: null }))
      .then((data: { user?: AccountProfile | null }) => {
        if (!active) return;
        if (data.user) {
          setUser(data.user);
          lastSyncedDirtyRef.current = dirtyVersionRef.current;
          hydrateAccountPreferences(data.user.preferences);
        }
      })
      .catch(() => undefined)
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, [hydrateAccountPreferences]);

  // Debounced sync of reader appearance changes back to signed-in account
  useEffect(() => {
    if (!user || dirtyVersion === 0 || dirtyVersion === lastSyncedDirtyRef.current) {
      return;
    }
    const currentVersion = dirtyVersion;
    const timer = setTimeout(async () => {
      try {
        lastSyncedDirtyRef.current = currentVersion;
        const res = await fetch("/api/preferences", {
          method: "PUT",
          credentials: "same-origin",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(preferences),
        });
        if (res.ok) {
          const data = (await res.json()) as { preferences?: ReaderPreferences };
          if (data.preferences) {
            setUser((prev) => (prev ? { ...prev, preferences: data.preferences! } : prev));
          }
        }
      } catch {
        // Keep local preferences intact if offline
      }
    }, 450);
    return () => clearTimeout(timer);
  }, [user, preferences, dirtyVersion]);

  const openAuthModal = useCallback((mode: "login" | "register" = "login") => {
    setAuthMode(mode);
    setAuthError(null);
    setModalOpen(true);
  }, []);

  const handleAuthSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setAuthError(null);
    setSubmitting(true);
    try {
      const endpoint = authMode === "login" ? "/api/auth/login" : "/api/auth/register";
      const payload =
        authMode === "login"
          ? { username: username.trim(), password }
          : {
              username: username.trim(),
              displayName: displayName.trim() || undefined,
              password,
            };
      const res = await fetch(endpoint, {
        method: "POST",
        credentials: "same-origin",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(payload),
      });
      const data = (await res.json()) as { user?: AccountProfile; error?: string };
      if (!res.ok || !data.user) {
        throw new Error(data.error || "Authentication failed");
      }
      lastSyncedDirtyRef.current = dirtyVersionRef.current;
      setUser(data.user);
      hydrateAccountPreferences(data.user.preferences);
      setModalOpen(false);
      setPassword("");
    } catch (err) {
      setAuthError(err instanceof Error ? err.message : "Authentication failed");
    } finally {
      setSubmitting(false);
    }
  };

  const logout = useCallback(async () => {
    try {
      await fetch("/api/auth/logout", {
        method: "POST",
        credentials: "same-origin",
      });
    } catch {
      // Clear local session state regardless
    }
    setUser(null);
  }, []);

  const getProgress = useCallback(
    (key: string): ReadingProgressEntry | undefined => user?.progress?.[key],
    [user]
  );

  const recordScrollProgress = useCallback(
    async (input: ScrollProgressInput) => {
      if (!user) return;
      try {
        const res = await fetch("/api/progress", {
          method: "PUT",
          credentials: "same-origin",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            key: input.key,
            type: input.type,
            slug: input.slug,
            bookSlug: input.bookSlug,
            progress: Math.round(input.progress),
          }),
        });
        if (res.ok) {
          const data = (await res.json()) as {
            progress?: Record<string, ReadingProgressEntry>;
          };
          if (data.progress) {
            setUser((prev) => (prev ? { ...prev, progress: data.progress! } : prev));
          }
        }
      } catch {
        // Ignore transient offline scroll sync failures
      }
    },
    [user]
  );

  const toggleReadStatus = useCallback(
    async (input: ProgressActionInput, explicitStatus?: "read" | "unread") => {
      if (!user) {
        openAuthModal("login");
        return;
      }

      const prevEntry = user.progress?.[input.key];
      const targetStatus: "read" | "unread" =
        explicitStatus ?? (prevEntry?.completed ? "unread" : "read");

      // Optimistic UI update
      const now = new Date().toISOString();
      const optimisticEntry: ReadingProgressEntry = {
        key: input.key,
        type: input.type,
        slug: input.slug,
        bookSlug: input.bookSlug,
        progress: targetStatus === "read" ? 100 : 0,
        completed: targetStatus === "read",
        manualStatus: targetStatus,
        lastReadAt: now,
        completedAt: targetStatus === "read" ? now : undefined,
      };
      setUser((prev) =>
        prev
          ? {
              ...prev,
              progress: { ...prev.progress, [input.key]: optimisticEntry },
            }
          : prev
      );

      try {
        const res = await fetch("/api/progress", {
          method: "PUT",
          credentials: "same-origin",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            key: input.key,
            type: input.type,
            slug: input.slug,
            bookSlug: input.bookSlug,
            manualStatus: targetStatus,
            completed: targetStatus === "read",
          }),
        });
        if (res.ok) {
          const data = (await res.json()) as {
            progress?: Record<string, ReadingProgressEntry>;
          };
          if (data.progress) {
            setUser((prev) => (prev ? { ...prev, progress: data.progress! } : prev));
          }
        }
      } catch {
        // Ignore network error
      }
    },
    [user, openAuthModal]
  );

  return (
    <AccountContext.Provider
      value={{
        user,
        loading,
        openAuthModal,
        logout,
        getProgress,
        recordScrollProgress,
        toggleReadStatus,
      }}
    >
      {children}

      {modalOpen && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4 backdrop-blur-xs"
          onClick={() => setModalOpen(false)}
        >
          <div
            className="paper-card w-full max-w-md rounded-2xl p-6"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="mb-4 flex items-center justify-between border-b border-dashed border-[var(--border)] pb-3">
              <div className="flex items-center gap-2">
                <span className="flex h-8 w-8 items-center justify-center rounded-lg bg-[var(--accent-soft)] text-[var(--accent)]">
                  <BookMarked className="h-4 w-4" />
                </span>
                <h2 className="font-serif text-lg font-bold text-[var(--ink)]">
                  {authMode === "login" ? t.account.signIn : t.account.createAccount}
                </h2>
              </div>
              <button
                type="button"
                onClick={() => setModalOpen(false)}
                aria-label="Close"
                className="rounded-lg p-1 text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
              >
                <X className="h-4 w-4" />
              </button>
            </div>

            <p className="mb-4 text-xs leading-relaxed text-[var(--ink-muted)]">
              {t.account.accountDesc}
            </p>

            {authError && (
              <div className="mb-3 rounded-lg border border-rose-300 bg-rose-50 px-3 py-2 text-xs font-medium text-rose-800 dark:border-rose-900 dark:bg-rose-950/50 dark:text-rose-200">
                {authError}
              </div>
            )}

            <form onSubmit={handleAuthSubmit} className="space-y-3 text-xs">
              <div>
                <label className="block font-semibold text-[var(--ink)]">
                  {t.account.username}
                </label>
                <div className="relative mt-1">
                  <User className="pointer-events-none absolute left-3 top-1/2 h-3.5 w-3.5 -translate-y-1/2 text-[var(--ink-muted)]" />
                  <input
                    type="text"
                    required
                    minLength={3}
                    maxLength={32}
                    autoComplete="username"
                    value={username}
                    onChange={(e) => setUsername(e.target.value)}
                    placeholder="hoangdev"
                    className="w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] py-2 pl-8 pr-3 text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:outline-none"
                  />
                </div>
              </div>

              {authMode === "register" && (
                <div>
                  <label className="block font-semibold text-[var(--ink)]">
                    {t.account.displayName}
                  </label>
                  <input
                    type="text"
                    maxLength={64}
                    value={displayName}
                    onChange={(e) => setDisplayName(e.target.value)}
                    placeholder="Hoang Ngo"
                    className="mt-1 w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-2 text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:outline-none"
                  />
                </div>
              )}

              <div>
                <label className="block font-semibold text-[var(--ink)]">
                  {t.account.password}
                </label>
                <div className="relative mt-1">
                  <Lock className="pointer-events-none absolute left-3 top-1/2 h-3.5 w-3.5 -translate-y-1/2 text-[var(--ink-muted)]" />
                  <input
                    type="password"
                    required
                    minLength={6}
                    autoComplete={authMode === "login" ? "current-password" : "new-password"}
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                    placeholder="••••••"
                    className="w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] py-2 pl-8 pr-3 text-xs text-[var(--ink)] focus:border-[var(--accent)] focus:outline-none"
                  />
                </div>
              </div>

              <button
                type="submit"
                disabled={submitting}
                className="w-full rounded-lg border border-black/15 bg-[var(--accent)] py-2.5 text-xs font-semibold text-white shadow-[2px_2px_0_0_var(--shadow-color)] transition-colors hover:bg-[var(--accent-hover)] disabled:opacity-50"
              >
                {authMode === "login" ? t.account.signInSubmit : t.account.registerSubmit}
              </button>
            </form>

            <div className="mt-4 border-t border-dashed border-[var(--border)] pt-3 text-center">
              <button
                type="button"
                onClick={() => {
                  setAuthMode((m) => (m === "login" ? "register" : "login"));
                  setAuthError(null);
                }}
                className="text-xs font-semibold text-[var(--accent)] hover:underline"
              >
                {authMode === "login" ? t.account.switchToRegister : t.account.switchToLogin}
              </button>
            </div>
          </div>
        </div>
      )}
    </AccountContext.Provider>
  );
}

export function useAccount() {
  return useContext(AccountContext);
}

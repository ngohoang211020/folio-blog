"use client";

import React, {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useState,
} from "react";
import type { ReaderPreferences } from "@/lib/types";
import {
  DARK_THEME_IDS,
  DEFAULT_READER_PREFERENCES,
  getThemeMeta,
  sanitizePreferences,
} from "@/lib/reader-themes";
import { WeatherOverlay } from "./WeatherOverlay";

export type Theme = "light" | "dark";

interface ThemeContextValue {
  theme: Theme;
  setTheme: (theme: Theme) => void;
  toggleTheme: () => void;
  preferences: ReaderPreferences;
  updatePreferences: (patch: Partial<ReaderPreferences>) => void;
  resetPreferences: () => void;
  hydrateAccountPreferences: (prefs: ReaderPreferences) => void;
  dirtyVersion: number;
}

const ThemeContext = createContext<ThemeContextValue>({
  theme: "light",
  setTheme: () => {},
  toggleTheme: () => {},
  preferences: DEFAULT_READER_PREFERENCES,
  updatePreferences: () => {},
  resetPreferences: () => {},
  hydrateAccountPreferences: () => {},
  dirtyVersion: 0,
});

function applyPreferencesToDom(prefs: ReaderPreferences): void {
  const root = document.documentElement;
  const isDark = DARK_THEME_IDS.has(prefs.themeId);
  root.dataset.theme = prefs.themeId;
  root.dataset.font = prefs.fontFamily;
  root.classList.toggle("dark", isDark);
  root.style.setProperty("--reader-font-scale", String(prefs.fontSize / 100));
  const lineHeight =
    prefs.lineHeight === "compact"
      ? "1.38"
      : prefs.lineHeight === "relaxed"
        ? "2.15"
        : "1.72";
  root.style.setProperty("--reader-line-height", lineHeight);

  try {
    localStorage.setItem("folio-prefs", JSON.stringify(prefs));
    localStorage.setItem("folio-theme", isDark ? "dark" : "light");
  } catch {
    // Ignore storage access errors
  }
}

export function ThemeProvider({ children }: { children: React.ReactNode }) {
  const [preferences, setPreferences] = useState<ReaderPreferences>(
    DEFAULT_READER_PREFERENCES
  );
  const [dirtyVersion, setDirtyVersion] = useState(0);
  const [mounted, setMounted] = useState(false);

  useEffect(() => {
    setMounted(true);
    let initial = DEFAULT_READER_PREFERENCES;
    try {
      const savedPrefs = localStorage.getItem("folio-prefs");
      if (savedPrefs) {
        initial = sanitizePreferences(JSON.parse(savedPrefs) as Partial<ReaderPreferences>);
      } else {
        const isDark = document.documentElement.classList.contains("dark");
        initial = {
          ...DEFAULT_READER_PREFERENCES,
          themeId: isDark ? "espresso" : "oat",
        };
      }
    } catch {
      const isDark = document.documentElement.classList.contains("dark");
      initial = {
        ...DEFAULT_READER_PREFERENCES,
        themeId: isDark ? "espresso" : "oat",
      };
    }
    setPreferences(initial);
    applyPreferencesToDom(initial);
  }, []);

  const updatePreferences = useCallback((patch: Partial<ReaderPreferences>) => {
    setPreferences((prev) => {
      const next = sanitizePreferences(patch, prev);
      applyPreferencesToDom(next);
      return next;
    });
    setDirtyVersion((v) => v + 1);
  }, []);

  const resetPreferences = useCallback(() => {
    setPreferences(DEFAULT_READER_PREFERENCES);
    applyPreferencesToDom(DEFAULT_READER_PREFERENCES);
    setDirtyVersion((v) => v + 1);
  }, []);

  // Hydrate server-saved account preferences without triggering a redundant PUT
  const hydrateAccountPreferences = useCallback((prefs: ReaderPreferences) => {
    const clean = sanitizePreferences(prefs);
    setPreferences(clean);
    applyPreferencesToDom(clean);
  }, []);

  const isDark = DARK_THEME_IDS.has(preferences.themeId);
  const currentThemeMeta = getThemeMeta(preferences.themeId);

  const setTheme = useCallback(
    (next: Theme) => {
      updatePreferences({ themeId: next === "dark" ? "espresso" : "oat" });
    },
    [updatePreferences]
  );

  const toggleTheme = useCallback(() => {
    updatePreferences({ themeId: isDark ? "oat" : "espresso" });
  }, [isDark, updatePreferences]);

  const dimAlpha =
    mounted && preferences.lightness < 100
      ? Math.min(0.45, ((100 - preferences.lightness) / 40) * 0.42)
      : 0;
  const boostAlpha =
    mounted && preferences.lightness > 100
      ? Math.min(0.28, ((preferences.lightness - 100) / 15) * 0.25)
      : 0;

  return (
    <ThemeContext.Provider
      value={{
        theme: isDark ? "dark" : "light",
        setTheme,
        toggleTheme,
        preferences,
        updatePreferences,
        resetPreferences,
        hydrateAccountPreferences,
        dirtyVersion,
      }}
    >
      {children}

      {/* Subtle seasonal / weather ambient overlay (snow, rain, petals, leaves, etc.) */}
      {mounted &&
        preferences.weatherEffects &&
        currentThemeMeta.weatherEffect !== "none" && (
          <WeatherOverlay effect={currentThemeMeta.weatherEffect} />
        )}

      {/* Safe viewport lightness & warm night overlays (never breaks position: fixed) */}
      {dimAlpha > 0 && (
        <div
          aria-hidden="true"
          className="pointer-events-none fixed inset-0 z-[90] transition-colors duration-150"
          style={{ backgroundColor: `rgba(10, 8, 6, ${dimAlpha.toFixed(3)})` }}
        />
      )}
      {boostAlpha > 0 && (
        <div
          aria-hidden="true"
          className="pointer-events-none fixed inset-0 z-[90] mix-blend-soft-light transition-colors duration-150"
          style={{ backgroundColor: `rgba(255, 253, 248, ${boostAlpha.toFixed(3)})` }}
        />
      )}
      {mounted && preferences.warmFilter && (
        <div
          aria-hidden="true"
          className="pointer-events-none fixed inset-0 z-[91] transition-colors duration-150"
          style={{
            backgroundColor: isDark
              ? "rgba(255, 162, 66, 0.06)"
              : "rgba(255, 162, 66, 0.11)",
            mixBlendMode: isDark ? "screen" : "multiply",
          }}
        />
      )}
    </ThemeContext.Provider>
  );
}

export function useTheme() {
  return useContext(ThemeContext);
}

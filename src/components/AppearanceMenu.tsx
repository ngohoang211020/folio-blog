"use client";

import React, { useEffect, useRef, useState } from "react";
import {
  Check,
  CloudRain,
  Eye,
  Flower2,
  Leaf,
  Minus,
  Plus,
  RotateCcw,
  Snowflake,
  Sparkles,
  Sun,
  SunMedium,
} from "lucide-react";
import type { ReaderThemeId } from "@/lib/types";
import { READER_THEMES } from "@/lib/reader-themes";
import { useTheme } from "./ThemeProvider";
import { useLocale } from "./LocaleProvider";
import { useAccount } from "./AccountProvider";

function WeatherThemeIcon({
  themeId,
  className = "h-3.5 w-3.5",
  style,
}: {
  themeId: ReaderThemeId;
  className?: string;
  style?: React.CSSProperties;
}) {
  switch (themeId) {
    case "spring":
      return <Flower2 className={className} style={style} />;
    case "summer":
      return <Sun className={className} style={style} />;
    case "autumn":
      return <Leaf className={className} style={style} />;
    case "winter":
      return <Snowflake className={className} style={style} />;
    case "rainy":
      return <CloudRain className={className} style={style} />;
    case "christmas":
      return <Sparkles className={className} style={style} />;
    default:
      return null;
  }
}

export function AppearanceMenu() {
  const { preferences, updatePreferences, resetPreferences } = useTheme();
  const { locale, setLocale, t } = useLocale();
  const { user } = useAccount();
  const [open, setOpen] = useState(false);
  const [draftFontSize, setDraftFontSize] = useState(preferences.fontSize);
  const menuRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    setDraftFontSize(preferences.fontSize);
  }, [preferences.fontSize]);

  const commitFontSize = (next: number) => {
    if (next !== preferences.fontSize) {
      updatePreferences({ fontSize: next });
    }
  };

  useEffect(() => {
    const onOutside = (e: MouseEvent) => {
      if (menuRef.current && !menuRef.current.contains(e.target as Node)) {
        setOpen(false);
      }
    };
    const onEscape = (e: KeyboardEvent) => {
      if (e.key === "Escape") setOpen(false);
    };
    document.addEventListener("mousedown", onOutside);
    window.addEventListener("keydown", onEscape);
    return () => {
      document.removeEventListener("mousedown", onOutside);
      window.removeEventListener("keydown", onEscape);
    };
  }, []);

  const currentThemeMeta =
    READER_THEMES.find((item) => item.id === preferences.themeId) ?? READER_THEMES[0];

  const lightThemes = READER_THEMES.filter((item) => item.group === "light");
  const darkThemes = READER_THEMES.filter((item) => item.group === "dark");
  const weatherThemes = READER_THEMES.filter((item) => item.group === "weather");

  return (
    <div className="relative" ref={menuRef}>
      <button
        type="button"
        onClick={() => setOpen((v) => !v)}
        aria-label={t.appearance.title}
        aria-expanded={open}
        title={t.appearance.title}
        className="flex h-[32px] shrink-0 items-center gap-1.5 whitespace-nowrap rounded-lg border border-[var(--border)] bg-[var(--bg)] px-2 text-[0.75rem] font-semibold text-[var(--ink)] transition-colors hover:border-[var(--accent)]"
      >
        {currentThemeMeta.group === "weather" ? (
          <WeatherThemeIcon
            themeId={currentThemeMeta.id}
            className="h-3.5 w-3.5"
            style={{ color: currentThemeMeta.accent }}
          />
        ) : (
          <span
            className="h-3 w-3 rounded-full border border-black/20"
            style={{ backgroundColor: currentThemeMeta.bg }}
          />
        )}
        <span className="font-serif text-[0.75rem]">Aa</span>
        <span className="hidden font-mono text-[0.625rem] text-[var(--ink-muted)] sm:inline">
          {locale.toUpperCase()}
        </span>
      </button>

      {open && (
        <div className="paper-card font-sans fixed left-3 right-3 top-[68px] z-50 max-h-[82vh] max-w-[calc(100vw-1.5rem)] overflow-y-auto rounded-2xl p-4 text-[0.75rem] sm:absolute sm:left-auto sm:right-0 sm:top-full sm:mt-2 sm:w-[320px]">
          <div className="mb-3 flex items-center justify-between border-b border-dashed border-[var(--border)] pb-2.5">
            <span className="font-serif text-[0.875rem] font-bold text-[var(--ink)]">
              {t.appearance.title}
            </span>
            <button
              type="button"
              onClick={resetPreferences}
              className="inline-flex items-center gap-1 rounded-md px-2 py-1 text-[0.6875rem] font-medium text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
            >
              <RotateCcw className="h-3 w-3" />
              {t.appearance.reset}
            </button>
          </div>

          <div className="space-y-4 text-xs">
            {/* Interface Language Switcher */}
            <div
              role="group"
              aria-label="Interface language"
              className="grid grid-cols-2 rounded-lg border border-[var(--border)] bg-[var(--bg)] p-0.5 text-[0.6875rem] font-semibold"
            >
              <button
                type="button"
                onClick={() => setLocale("en")}
                className={`rounded-md py-1 transition-colors ${
                  locale === "en"
                    ? "bg-[var(--accent)] text-white"
                    : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                }`}
              >
                English (EN)
              </button>
              <button
                type="button"
                onClick={() => setLocale("vi")}
                className={`rounded-md py-1 transition-colors ${
                  locale === "vi"
                    ? "bg-[var(--accent)] text-white"
                    : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                }`}
              >
                Tiếng Việt (VI)
              </button>
            </div>

            {/* Theme Background Swatches */}
            <div>
              <div className="mb-1.5 flex items-center justify-between text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                <span>{t.appearance.lightThemes}</span>
                <span>{currentThemeMeta[locale === "vi" ? "labelVi" : "labelEn"]}</span>
              </div>
              <div className="grid grid-cols-4 gap-2">
                {lightThemes.map((item) => {
                  const active = item.id === preferences.themeId;
                  return (
                    <button
                      key={item.id}
                      type="button"
                      onClick={() => updatePreferences({ themeId: item.id })}
                      className={`group flex flex-col items-center gap-1 rounded-xl border p-2 transition-colors ${
                        active
                          ? "border-[var(--accent)] ring-1 ring-[var(--accent)]"
                          : "border-[var(--border)] hover:border-[var(--ink-muted)]"
                      }`}
                      style={{ backgroundColor: item.bg, color: item.ink }}
                    >
                      <span className="flex h-5 w-5 items-center justify-center rounded-full border border-black/15" style={{ backgroundColor: item.surface }}>
                        {active && <Check className="h-3 w-3" style={{ color: item.accent }} />}
                      </span>
                      <span className="truncate text-[0.625rem] font-semibold">
                        {locale === "vi" ? item.labelVi : item.labelEn}
                      </span>
                    </button>
                  );
                })}
              </div>

              <div className="mt-2.5 mb-1.5 text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                {t.appearance.darkThemes}
              </div>
              <div className="grid grid-cols-3 gap-2">
                {darkThemes.map((item) => {
                  const active = item.id === preferences.themeId;
                  return (
                    <button
                      key={item.id}
                      type="button"
                      onClick={() => updatePreferences({ themeId: item.id })}
                      className={`group flex flex-col items-center gap-1 rounded-xl border p-2 transition-colors ${
                        active
                          ? "border-[var(--accent)] ring-1 ring-[var(--accent)]"
                          : "border-[var(--border)] hover:border-[var(--ink-muted)]"
                      }`}
                      style={{ backgroundColor: item.bg, color: item.ink }}
                    >
                      <span className="flex h-5 w-5 items-center justify-center rounded-full border border-white/15" style={{ backgroundColor: item.surface }}>
                        {active && <Check className="h-3 w-3" style={{ color: item.accent }} />}
                      </span>
                      <span className="truncate text-[0.625rem] font-semibold">
                        {locale === "vi" ? item.labelVi : item.labelEn}
                      </span>
                    </button>
                  );
                })}
              </div>

              {/* Seasons & Weather Themes */}
              <div className="mt-3 mb-1.5 flex items-center justify-between text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                <span>{t.appearance.weatherThemes}</span>
              </div>
              <div className="grid grid-cols-3 gap-2">
                {weatherThemes.map((item) => {
                  const active = item.id === preferences.themeId;
                  return (
                    <button
                      key={item.id}
                      type="button"
                      onClick={() => updatePreferences({ themeId: item.id })}
                      className={`group flex flex-col items-center gap-1 rounded-xl border p-2 transition-colors ${
                        active
                          ? "border-[var(--accent)] ring-1 ring-[var(--accent)]"
                          : "border-[var(--border)] hover:border-[var(--ink-muted)]"
                      }`}
                      style={{ backgroundColor: item.bg, color: item.ink }}
                    >
                      <span
                        className={`flex h-6 w-6 items-center justify-center rounded-full border ${
                          item.isDark ? "border-white/15" : "border-black/10"
                        }`}
                        style={{ backgroundColor: item.surface }}
                      >
                        <WeatherThemeIcon
                          themeId={item.id}
                          className="h-3.5 w-3.5"
                          style={{ color: item.accent }}
                        />
                      </span>
                      <span className="truncate text-[0.625rem] font-semibold">
                        {locale === "vi" ? item.labelVi : item.labelEn}
                      </span>
                    </button>
                  );
                })}
              </div>

              {currentThemeMeta.weatherEffect !== "none" && (
                <label className="mt-2.5 flex cursor-pointer items-center justify-between rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-1.5">
                  <span className="inline-flex items-center gap-1.5 font-medium text-[var(--ink)]">
                    <WeatherThemeIcon
                      themeId={currentThemeMeta.id}
                      className="h-3.5 w-3.5 text-[var(--accent)]"
                    />
                    {t.appearance.weatherEffects}
                  </span>
                  <input
                    type="checkbox"
                    checked={preferences.weatherEffects}
                    onChange={(e) =>
                      updatePreferences({ weatherEffects: e.target.checked })
                    }
                    className="h-3.5 w-3.5 accent-[var(--accent)]"
                  />
                </label>
              )}
            </div>

            {/* Font Size Stepper + Slider */}
            <div className="border-t border-dashed border-[var(--border)] pt-3">
              <div className="mb-1.5 flex items-center justify-between">
                <span className="text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                  {t.appearance.fontSize}
                </span>
                <span className="font-mono text-[0.6875rem] font-bold text-[var(--accent)]">
                  {draftFontSize}%
                </span>
              </div>
              <div className="flex items-center gap-2">
                <button
                  type="button"
                  onClick={() => updatePreferences({ fontSize: preferences.fontSize - 5 })}
                  aria-label="Decrease font size"
                  className="flex h-8 w-8 shrink-0 items-center justify-center rounded-lg border border-[var(--border)] bg-[var(--bg)] text-[var(--ink)] hover:border-[var(--accent)]"
                >
                  <Minus className="h-3.5 w-3.5" />
                </button>
                <input
                  type="range"
                  min={85}
                  max={135}
                  step={5}
                  value={draftFontSize}
                  onChange={(e) => {
                    const next = Number(e.target.value);
                    setDraftFontSize(next);
                    document.documentElement.style.setProperty(
                      "--reader-font-scale",
                      String(next / 100)
                    );
                  }}
                  onPointerUp={(e) => commitFontSize(Number(e.currentTarget.value))}
                  onTouchEnd={(e) => commitFontSize(Number(e.currentTarget.value))}
                  onKeyUp={(e) => commitFontSize(Number(e.currentTarget.value))}
                  onBlur={(e) => commitFontSize(Number(e.currentTarget.value))}
                  aria-label={t.appearance.fontSize}
                  className="h-1.5 w-full cursor-pointer accent-[var(--accent)]"
                />
                <button
                  type="button"
                  onClick={() => updatePreferences({ fontSize: preferences.fontSize + 5 })}
                  aria-label="Increase font size"
                  className="flex h-8 w-8 shrink-0 items-center justify-center rounded-lg border border-[var(--border)] bg-[var(--bg)] text-[var(--ink)] hover:border-[var(--accent)]"
                >
                  <Plus className="h-3.5 w-3.5" />
                </button>
              </div>
            </div>

            {/* Lightness / Screen Dimmer Slider + Warm Filter */}
            <div className="border-t border-dashed border-[var(--border)] pt-3">
              <div className="mb-1.5 flex items-center justify-between">
                <span className="inline-flex items-center gap-1 text-[0.6875rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                  <SunMedium className="h-3.5 w-3.5 text-[var(--accent)]" />
                  {t.appearance.lightness}
                </span>
                <span className="font-mono text-[0.6875rem] font-bold text-[var(--accent)]">
                  {preferences.lightness}%
                </span>
              </div>
              <input
                type="range"
                min={60}
                max={115}
                step={5}
                value={preferences.lightness}
                onChange={(e) => updatePreferences({ lightness: Number(e.target.value) })}
                aria-label={t.appearance.lightness}
                className="h-1.5 w-full cursor-pointer accent-[var(--accent)]"
              />

              <label className="mt-2.5 flex cursor-pointer items-center justify-between rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-1.5">
                <span className="inline-flex items-center gap-1.5 font-medium text-[var(--ink)]">
                  <Eye className="h-3.5 w-3.5 text-amber-600 dark:text-amber-400" />
                  {t.appearance.warmFilter}
                </span>
                <input
                  type="checkbox"
                  checked={preferences.warmFilter}
                  onChange={(e) => updatePreferences({ warmFilter: e.target.checked })}
                  className="h-3.5 w-3.5 accent-[var(--accent)]"
                />
              </label>
            </div>

            {/* Font Family & Line Spacing (stacked full-width rows to prevent text overlap) */}
            <div className="space-y-3 border-t border-dashed border-[var(--border)] pt-3">
              <div>
                <div className="mb-1.5 text-[0.625rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                  {t.appearance.typography}
                </div>
                <div className="grid grid-cols-2 gap-1 rounded-lg border border-[var(--border)] bg-[var(--bg)] p-0.5 text-[0.6875rem]">
                  <button
                    type="button"
                    onClick={() => updatePreferences({ fontFamily: "serif" })}
                    className={`whitespace-nowrap rounded-md py-1.5 font-serif font-semibold transition-colors ${
                      preferences.fontFamily === "serif"
                        ? "bg-[var(--accent)] text-white"
                        : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                    }`}
                  >
                    Serif
                  </button>
                  <button
                    type="button"
                    onClick={() => updatePreferences({ fontFamily: "sans" })}
                    className={`whitespace-nowrap rounded-md py-1.5 font-sans font-semibold transition-colors ${
                      preferences.fontFamily === "sans"
                        ? "bg-[var(--accent)] text-white"
                        : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                    }`}
                  >
                    Sans
                  </button>
                </div>
              </div>

              <div>
                <div className="mb-1.5 text-[0.625rem] font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                  {t.appearance.lineSpacing}
                </div>
                <div className="grid grid-cols-3 gap-1 rounded-lg border border-[var(--border)] bg-[var(--bg)] p-0.5 text-[0.6875rem]">
                  {(
                    [
                      { id: "compact", label: t.appearance.compact },
                      { id: "normal", label: t.appearance.normal },
                      { id: "relaxed", label: t.appearance.airy },
                    ] as const
                  ).map((item) => (
                    <button
                      key={item.id}
                      type="button"
                      onClick={() => updatePreferences({ lineHeight: item.id })}
                      className={`whitespace-nowrap rounded-md px-2 py-1.5 font-sans font-semibold transition-colors ${
                        preferences.lineHeight === item.id
                          ? "bg-[var(--accent)] text-white"
                          : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                      }`}
                    >
                      {item.label}
                    </button>
                  ))}
                </div>
              </div>
            </div>

            {user && (
              <div className="border-t border-dashed border-[var(--border)] pt-2 text-center font-mono text-[0.625rem] text-[var(--ink-muted)]">
                {t.appearance.syncedTo}{" "}
                <strong className="text-[var(--ink)]">@{user.username}</strong>
              </div>
            )}
          </div>
        </div>
      )}
    </div>
  );
}

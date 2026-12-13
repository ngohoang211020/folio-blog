"use client";

import React, { useEffect, useState } from "react";
import { Download, Smartphone, WifiOff, X } from "lucide-react";
import { useLocale } from "./LocaleProvider";

interface BeforeInstallPromptEvent extends Event {
  prompt: () => Promise<void>;
  userChoice: Promise<{ outcome: "accepted" | "dismissed" }>;
}

const DISMISS_KEY = "folio-pwa-dismissed";

export function PwaManager() {
  const { t } = useLocale();
  const [deferredPrompt, setDeferredPrompt] = useState<BeforeInstallPromptEvent | null>(null);
  const [showIosHint, setShowIosHint] = useState(false);
  const [dismissed, setDismissed] = useState(true);
  const [isOnline, setIsOnline] = useState(true);

  useEffect(() => {
    setIsOnline(navigator.onLine);
    const onOnline = () => setIsOnline(true);
    const onOffline = () => setIsOnline(false);
    window.addEventListener("online", onOnline);
    window.addEventListener("offline", onOffline);

    let isDismissed = false;
    try {
      isDismissed = localStorage.getItem(DISMISS_KEY) === "1";
    } catch {
      isDismissed = false;
    }
    setDismissed(isDismissed);

    // Register Service Worker on secure origin or localhost
    if (
      "serviceWorker" in navigator &&
      (window.location.protocol === "https:" ||
        window.location.hostname === "localhost" ||
        window.location.hostname === "127.0.0.1")
    ) {
      navigator.serviceWorker
        .register("/sw.js", { scope: "/" })
        .catch(() => undefined);
    }

    const onBeforeInstall = (e: Event) => {
      e.preventDefault();
      setDeferredPrompt(e as BeforeInstallPromptEvent);
    };
    window.addEventListener("beforeinstallprompt", onBeforeInstall);

    // Detect iOS Safari not already running standalone
    const ua = window.navigator.userAgent || "";
    const isIos = /iPad|iPhone|iPod/.test(ua) && !("MSStream" in window);
    const isStandalone =
      window.matchMedia?.("(display-mode: standalone)").matches ||
      ("standalone" in window.navigator &&
        Boolean((window.navigator as Navigator & { standalone?: boolean }).standalone));
    if (isIos && !isStandalone && !isDismissed) {
      setShowIosHint(true);
    }

    return () => {
      window.removeEventListener("online", onOnline);
      window.removeEventListener("offline", onOffline);
      window.removeEventListener("beforeinstallprompt", onBeforeInstall);
    };
  }, []);

  const handleInstallClick = async () => {
    if (!deferredPrompt) return;
    await deferredPrompt.prompt();
    const choice = await deferredPrompt.userChoice;
    if (choice.outcome === "accepted") {
      setDeferredPrompt(null);
      setDismissed(true);
    }
  };

  const handleDismiss = () => {
    setDismissed(true);
    setShowIosHint(false);
    try {
      localStorage.setItem(DISMISS_KEY, "1");
    } catch {
      // Ignore storage errors
    }
  };

  return (
    <>
      {!isOnline && (
        <div className="fixed bottom-20 left-4 right-4 z-50 mx-auto max-w-md md:bottom-5 md:left-auto md:right-5">
          <div className="paper-card flex items-center gap-2 rounded-xl px-3.5 py-2 text-xs font-medium text-[var(--ink)]">
            <WifiOff className="h-3.5 w-3.5 shrink-0 text-[var(--accent)]" />
            <span>{t.pwa.offlineBadge}</span>
          </div>
        </div>
      )}

      {!dismissed && deferredPrompt && (
        <div className="fixed bottom-20 left-4 right-4 z-50 mx-auto max-w-sm md:bottom-5 md:left-auto md:right-5">
          <div className="paper-card flex items-start gap-3 rounded-xl p-3.5">
            <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-lg bg-[var(--accent-soft)] text-[var(--accent)]">
              <Smartphone className="h-4 w-4" />
            </div>
            <div className="min-w-0 flex-1">
              <div className="text-xs font-bold text-[var(--ink)]">{t.pwa.installTitle}</div>
              <p className="mt-0.5 text-[0.6875rem] leading-snug text-[var(--ink-muted)]">
                {t.pwa.installDesc}
              </p>
              <div className="mt-2.5 flex items-center gap-2">
                <button
                  type="button"
                  onClick={handleInstallClick}
                  className="inline-flex items-center gap-1 rounded-md bg-[var(--accent)] px-2.5 py-1 text-[0.6875rem] font-semibold text-white hover:bg-[var(--accent-hover)]"
                >
                  <Download className="h-3 w-3" />
                  {t.pwa.installBtn}
                </button>
                <button
                  type="button"
                  onClick={handleDismiss}
                  className="rounded-md px-2 py-1 text-[0.6875rem] font-medium text-[var(--ink-muted)] hover:text-[var(--ink)]"
                >
                  {t.pwa.dismissBtn}
                </button>
              </div>
            </div>
            <button
              type="button"
              onClick={handleDismiss}
              aria-label="Close install prompt"
              className="text-[var(--ink-muted)] hover:text-[var(--ink)]"
            >
              <X className="h-3.5 w-3.5" />
            </button>
          </div>
        </div>
      )}

      {!dismissed && !deferredPrompt && showIosHint && (
        <div className="fixed bottom-20 left-4 right-4 z-50 mx-auto max-w-sm md:hidden">
          <div className="paper-card flex items-start gap-2.5 rounded-xl p-3 text-xs">
            <Smartphone className="mt-0.5 h-4 w-4 shrink-0 text-[var(--accent)]" />
            <div className="flex-1">
              <div className="font-bold text-[var(--ink)]">{t.pwa.installTitle}</div>
              <p className="mt-0.5 text-[0.6875rem] text-[var(--ink-muted)]">{t.pwa.iosHint}</p>
            </div>
            <button
              type="button"
              onClick={handleDismiss}
              aria-label="Dismiss iOS install hint"
              className="text-[var(--ink-muted)]"
            >
              <X className="h-3.5 w-3.5" />
            </button>
          </div>
        </div>
      )}
    </>
  );
}

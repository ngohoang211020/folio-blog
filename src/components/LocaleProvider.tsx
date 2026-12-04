"use client";

import React, { createContext, useContext, useEffect, useState } from "react";
import { MESSAGES, type Locale, type Messages } from "@/lib/i18n";

interface LocaleContextValue {
  locale: Locale;
  setLocale: (locale: Locale) => void;
  toggleLocale: () => void;
  t: Messages;
}

const LocaleContext = createContext<LocaleContextValue>({
  locale: "en",
  setLocale: () => {},
  toggleLocale: () => {},
  t: MESSAGES.en,
});

export function LocaleProvider({ children }: { children: React.ReactNode }) {
  const [locale, setLocaleState] = useState<Locale>("en");

  useEffect(() => {
    try {
      const saved = localStorage.getItem("folio-locale");
      if (saved === "vi" || saved === "en") {
        setLocaleState(saved);
        document.documentElement.lang = saved;
      }
    } catch {
      // Ignore storage access errors
    }
  }, []);

  const applyLocale = (next: Locale) => {
    setLocaleState(next);
    document.documentElement.lang = next;
    try {
      localStorage.setItem("folio-locale", next);
    } catch {
      // Ignore storage errors
    }
  };

  const toggleLocale = () => {
    applyLocale(locale === "en" ? "vi" : "en");
  };

  return (
    <LocaleContext.Provider
      value={{
        locale,
        setLocale: applyLocale,
        toggleLocale,
        t: MESSAGES[locale],
      }}
    >
      {children}
    </LocaleContext.Provider>
  );
}

export function useLocale() {
  return useContext(LocaleContext);
}

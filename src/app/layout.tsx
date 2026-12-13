import type { Metadata, Viewport } from "next";
import {
  Be_Vietnam_Pro,
  Fraunces,
  IBM_Plex_Mono,
  Patrick_Hand,
} from "next/font/google";
import "katex/dist/katex.min.css";
import "./globals.css";
import { ThemeProvider } from "@/components/ThemeProvider";
import { LocaleProvider } from "@/components/LocaleProvider";
import { AccountProvider } from "@/components/AccountProvider";
import { Navbar } from "@/components/Navbar";
import { PwaManager } from "@/components/PwaManager";
import { MobileBottomNav } from "@/components/MobileBottomNav";
import { SITE_CONFIG } from "@/lib/site-config";

const beVietnam = Be_Vietnam_Pro({
  subsets: ["latin", "vietnamese"],
  weight: ["400", "500", "600", "700"],
  variable: "--font-be-vietnam",
  display: "swap",
});

const fraunces = Fraunces({
  subsets: ["latin", "vietnamese"],
  variable: "--font-fraunces",
  display: "swap",
});

const ibmPlexMono = IBM_Plex_Mono({
  subsets: ["latin", "vietnamese"],
  weight: ["400", "500", "600"],
  variable: "--font-ibm-mono",
  display: "swap",
});

const patrickHand = Patrick_Hand({
  subsets: ["latin", "vietnamese"],
  weight: "400",
  variable: "--font-patrick-hand",
  display: "swap",
});

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  viewportFit: "cover",
  themeColor: [
    { media: "(prefers-color-scheme: light)", color: "#F6F1E7" },
    { media: "(prefers-color-scheme: dark)", color: "#181512" },
  ],
};

export const metadata: Metadata = {
  title: {
    default: `${SITE_CONFIG.name} — ${SITE_CONFIG.tagline}`,
    template: `%s | ${SITE_CONFIG.name}`,
  },
  description: SITE_CONFIG.description,
  manifest: "/manifest.webmanifest",
  appleWebApp: {
    capable: true,
    statusBarStyle: "default",
    title: SITE_CONFIG.name,
  },
  icons: {
    icon: [
      { url: "/icons/icon-192.png", sizes: "192x192", type: "image/png" },
      { url: "/icons/icon-512.png", sizes: "512x512", type: "image/png" },
      { url: "/icons/icon.svg", type: "image/svg+xml" },
    ],
    apple: [
      { url: "/icons/apple-touch-icon.png", sizes: "180x180", type: "image/png" },
    ],
  },
};

const themeInitScript = `
  (function() {
    try {
      var darkThemes = { dusk: 1, espresso: 1, amoled: 1, rainy: 1, christmas: 1 };
      var rawPrefs = localStorage.getItem('folio-prefs');
      if (rawPrefs) {
        var p = JSON.parse(rawPrefs);
        var tid = typeof p.themeId === 'string' ? p.themeId : 'oat';
        document.documentElement.dataset.theme = tid;
        document.documentElement.dataset.font = p.fontFamily === 'sans' ? 'sans' : 'serif';
        if (darkThemes[tid]) {
          document.documentElement.classList.add('dark');
        } else {
          document.documentElement.classList.remove('dark');
        }
        if (typeof p.fontSize === 'number') {
          document.documentElement.style.setProperty('--reader-font-scale', String(p.fontSize / 100));
        }
        if (p.lineHeight === 'compact') {
          document.documentElement.style.setProperty('--reader-line-height', '1.38');
        } else if (p.lineHeight === 'relaxed') {
          document.documentElement.style.setProperty('--reader-line-height', '2.15');
        } else {
          document.documentElement.style.setProperty('--reader-line-height', '1.72');
        }
        return;
      }
      document.documentElement.dataset.font = 'serif';
      var saved = localStorage.getItem('folio-theme');
      var prefersDark = window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches;
      if (saved === 'dark' || (!saved && prefersDark)) {
        document.documentElement.dataset.theme = 'espresso';
        document.documentElement.classList.add('dark');
      } else {
        document.documentElement.dataset.theme = 'oat';
        document.documentElement.classList.remove('dark');
      }
    } catch (e) {}
  })();
`;

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html
      lang="en"
      suppressHydrationWarning
      className={`${beVietnam.variable} ${fraunces.variable} ${ibmPlexMono.variable} ${patrickHand.variable}`}
    >
      <head>
        <script dangerouslySetInnerHTML={{ __html: themeInitScript }} />
      </head>
      <body className="min-h-screen flex flex-col antialiased">
        <ThemeProvider>
          <LocaleProvider>
            <AccountProvider>
              <Navbar siteName={SITE_CONFIG.name} />
              <div className="flex-1">{children}</div>
              <footer className="border-t border-dashed border-[var(--border)] bg-[var(--surface)]/65 pt-8 pb-24 text-xs text-[var(--ink-muted)] md:py-8">
                <div className="mx-auto flex max-w-7xl flex-col items-center justify-between gap-4 px-4 sm:flex-row sm:px-6 lg:px-8">
                  <div className="flex flex-wrap items-center gap-2">
                    <span className="font-serif text-sm font-bold text-[var(--ink)]">
                      {SITE_CONFIG.name}
                    </span>
                    <span>·</span>
                    <span className="font-hand text-base text-[var(--accent)]">
                      ~ hand-kept engineering notebook &amp; book shelf
                    </span>
                  </div>
                  <div className="flex items-center gap-3 font-mono text-[0.6875rem]">
                    <span>Markdown</span>
                    <span>·</span>
                    <span>Mermaid</span>
                    <span>·</span>
                    <span>KaTeX</span>
                    <span>·</span>
                    <span>PDF Web-Comic</span>
                  </div>
                </div>
              </footer>
              <PwaManager />
              <MobileBottomNav />
            </AccountProvider>
          </LocaleProvider>
        </ThemeProvider>
      </body>
    </html>
  );
}

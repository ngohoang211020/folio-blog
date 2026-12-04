import type {
  ReaderFontFamily,
  ReaderLineHeight,
  ReaderPreferences,
  ReaderThemeId,
  WeatherEffectType,
} from "./types";

export interface ReaderThemeMeta {
  id: ReaderThemeId;
  labelEn: string;
  labelVi: string;
  group: "light" | "dark" | "weather";
  isDark: boolean;
  weatherEffect: WeatherEffectType;
  bg: string;
  surface: string;
  ink: string;
  accent: string;
}

export const READER_THEMES: ReaderThemeMeta[] = [
  {
    id: "oat",
    labelEn: "Warm Oat",
    labelVi: "Giấy Kem",
    group: "light",
    isDark: false,
    weatherEffect: "none",
    bg: "#F6F1E7",
    surface: "#FFFDF8",
    ink: "#221D1A",
    accent: "#C85A32",
  },
  {
    id: "paper",
    labelEn: "Crisp Ivory",
    labelVi: "Trắng Sách",
    group: "light",
    isDark: false,
    weatherEffect: "none",
    bg: "#FAF9F5",
    surface: "#FFFFFF",
    ink: "#1A1816",
    accent: "#B84E27",
  },
  {
    id: "sepia",
    labelEn: "Sepia",
    labelVi: "Giấy Cũ",
    group: "light",
    isDark: false,
    weatherEffect: "none",
    bg: "#EFE4CE",
    surface: "#F7EFDE",
    ink: "#2E2318",
    accent: "#A94922",
  },
  {
    id: "sage",
    labelEn: "Matcha Sage",
    labelVi: "Xanh Dịu",
    group: "light",
    isDark: false,
    weatherEffect: "none",
    bg: "#EBF0E6",
    surface: "#F6F9F3",
    ink: "#1D2721",
    accent: "#2F6F56",
  },
  {
    id: "dusk",
    labelEn: "Slate Dusk",
    labelVi: "Xám Đêm",
    group: "dark",
    isDark: true,
    weatherEffect: "none",
    bg: "#161B24",
    surface: "#1E2531",
    ink: "#E9EEF6",
    accent: "#E8825A",
  },
  {
    id: "espresso",
    labelEn: "Espresso",
    labelVi: "Cà Phê Tối",
    group: "dark",
    isDark: true,
    weatherEffect: "none",
    bg: "#181512",
    surface: "#211D19",
    ink: "#F3ECE2",
    accent: "#E8825A",
  },
  {
    id: "amoled",
    labelEn: "Ink Black",
    labelVi: "Đen Tuyền",
    group: "dark",
    isDark: true,
    weatherEffect: "none",
    bg: "#0C0B0A",
    surface: "#141210",
    ink: "#EDE6DC",
    accent: "#E8925A",
  },
  {
    id: "spring",
    labelEn: "Spring",
    labelVi: "Mùa Xuân",
    group: "weather",
    isDark: false,
    weatherEffect: "petals",
    bg: "#FDF5F7",
    surface: "#FFFDFE",
    ink: "#2B1C22",
    accent: "#C84B70",
  },
  {
    id: "summer",
    labelEn: "Summer",
    labelVi: "Mùa Hè",
    group: "weather",
    isDark: false,
    weatherEffect: "sunbeams",
    bg: "#FCF7EA",
    surface: "#FFFDF7",
    ink: "#262015",
    accent: "#D97706",
  },
  {
    id: "autumn",
    labelEn: "Autumn",
    labelVi: "Mùa Thu",
    group: "weather",
    isDark: false,
    weatherEffect: "leaves",
    bg: "#F6EDE1",
    surface: "#FDF7EE",
    ink: "#2B1E15",
    accent: "#C2410C",
  },
  {
    id: "winter",
    labelEn: "Winter Snow",
    labelVi: "Mùa Đông",
    group: "weather",
    isDark: false,
    weatherEffect: "snow",
    bg: "#EDF4FB",
    surface: "#F8FCFF",
    ink: "#162536",
    accent: "#2563EB",
  },
  {
    id: "rainy",
    labelEn: "Rainy Day",
    labelVi: "Ngày Mưa",
    group: "weather",
    isDark: true,
    weatherEffect: "rain",
    bg: "#121A24",
    surface: "#192330",
    ink: "#E6EEF8",
    accent: "#60A5FA",
  },
  {
    id: "christmas",
    labelEn: "Christmas",
    labelVi: "Giáng Sinh",
    group: "weather",
    isDark: true,
    weatherEffect: "christmas",
    bg: "#0F1D18",
    surface: "#162922",
    ink: "#F4EFE6",
    accent: "#E04F5F",
  },
];

export const LIGHT_THEME_IDS: ReadonlySet<ReaderThemeId> = new Set(
  READER_THEMES.filter((t) => !t.isDark).map((t) => t.id)
);

export const DARK_THEME_IDS: ReadonlySet<ReaderThemeId> = new Set(
  READER_THEMES.filter((t) => t.isDark).map((t) => t.id)
);

export function getThemeMeta(themeId: ReaderThemeId): ReaderThemeMeta {
  return READER_THEMES.find((t) => t.id === themeId) ?? READER_THEMES[0];
}

const VALID_THEME_IDS: ReadonlySet<string> = new Set(READER_THEMES.map((t) => t.id));

export const DEFAULT_READER_PREFERENCES: ReaderPreferences = {
  themeId: "oat",
  fontSize: 100,
  lightness: 100,
  warmFilter: false,
  weatherEffects: true,
  fontFamily: "serif",
  lineHeight: "normal",
};

export function sanitizePreferences(
  input: Partial<ReaderPreferences> | undefined,
  base: ReaderPreferences = DEFAULT_READER_PREFERENCES
): ReaderPreferences {
  const rawTheme = input?.themeId;
  const themeId: ReaderThemeId =
    typeof rawTheme === "string" && VALID_THEME_IDS.has(rawTheme)
      ? (rawTheme as ReaderThemeId)
      : base.themeId;

  const rawFontSize =
    typeof input?.fontSize === "number" && Number.isFinite(input.fontSize)
      ? Math.round(input.fontSize)
      : base.fontSize;
  const fontSize = Math.min(135, Math.max(85, rawFontSize));

  const rawLightness =
    typeof input?.lightness === "number" && Number.isFinite(input.lightness)
      ? Math.round(input.lightness)
      : base.lightness;
  const lightness = Math.min(115, Math.max(60, rawLightness));

  const warmFilter =
    typeof input?.warmFilter === "boolean" ? input.warmFilter : base.warmFilter;

  const weatherEffects =
    typeof input?.weatherEffects === "boolean"
      ? input.weatherEffects
      : base.weatherEffects;

  const fontFamily: ReaderFontFamily =
    input?.fontFamily === "sans" || input?.fontFamily === "serif"
      ? input.fontFamily
      : base.fontFamily;

  const lineHeight: ReaderLineHeight =
    input?.lineHeight === "compact" ||
    input?.lineHeight === "normal" ||
    input?.lineHeight === "relaxed"
      ? input.lineHeight
      : base.lineHeight;

  return {
    themeId,
    fontSize,
    lightness,
    warmFilter,
    weatherEffects,
    fontFamily,
    lineHeight,
  };
}

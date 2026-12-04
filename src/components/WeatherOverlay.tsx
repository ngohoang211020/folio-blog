"use client";

import React from "react";
import type { WeatherEffectType } from "@/lib/types";

interface ParticleSpec {
  left: number; // 0..100 vw
  top?: number; // 0..100 vh (for stationary twinkles / sun motes)
  size: number; // px
  duration: number; // seconds
  delay: number; // negative seconds so animation is already mid-flight
  drift: number; // px horizontal sway
  opacity: number;
  variant: number;
}

// Deterministic pseudo-random generator (avoids hydration mismatch)
function buildParticles(count: number, seed: number): ParticleSpec[] {
  const list: ParticleSpec[] = [];
  let s = seed;
  const next = () => {
    s = (s * 1664525 + 1013904223) % 4294967296;
    return s / 4294967296;
  };
  for (let i = 0; i < count; i += 1) {
    const u1 = next();
    const u2 = next();
    const u3 = next();
    const u4 = next();
    const u5 = next();
    list.push({
      left: Math.round(((i + u1) / count) * 1000) / 10,
      top: Math.round(u2 * 880) / 10,
      size: 4 + Math.round(u3 * 6),
      duration: 8 + Math.round(u4 * 100) / 10,
      delay: -Math.round(u5 * 140) / 10,
      drift: Math.round((u1 - 0.5) * 64),
      opacity: 0.35 + Math.round(u3 * 45) / 100,
      variant: i % 3,
    });
  }
  return list;
}

const SNOW_PARTICLES = buildParticles(34, 101);
const RAIN_PARTICLES = buildParticles(42, 202);
const PETAL_PARTICLES = buildParticles(22, 303);
const LEAF_PARTICLES = buildParticles(18, 404);
const TWINKLE_PARTICLES = buildParticles(16, 505);
const SUN_MOTES = buildParticles(14, 606);

const LEAF_COLORS = ["#D97706", "#C2410C", "#B45309"];
const PETAL_COLORS = ["#F9A8D4", "#F472B6", "#FBCFE8"];
const TWINKLE_COLORS = ["#FCD34D", "#F87171", "#86EFAC"];

export function WeatherOverlay({ effect }: { effect: WeatherEffectType }) {
  if (effect === "none") return null;

  return (
    <div
      aria-hidden="true"
      data-weather-effect={effect}
      className="weather-overlay-layer pointer-events-none fixed inset-0 z-[45] overflow-hidden select-none"
    >
      {/* Winter Snow */}
      {effect === "snow" &&
        SNOW_PARTICLES.map((p, idx) => (
          <span
            key={idx}
            className="weather-snow absolute top-0 rounded-full"
            style={
              {
                left: `${p.left}%`,
                width: `${p.size}px`,
                height: `${p.size}px`,
                opacity: p.opacity,
                backgroundColor: p.variant === 0 ? "#FFFFFF" : "#BFDBFE",
                boxShadow: "0 0 6px rgba(147, 197, 253, 0.7)",
                "--dur": `${p.duration}s`,
                "--delay": `${p.delay}s`,
                "--drift": `${p.drift}px`,
              } as React.CSSProperties
            }
          />
        ))}

      {/* Rainy Day */}
      {effect === "rain" && (
        <>
          <div
            className="absolute inset-x-0 top-0 h-40 opacity-35"
            style={{
              background:
                "linear-gradient(180deg, rgba(96, 165, 250, 0.16) 0%, transparent 100%)",
            }}
          />
          {RAIN_PARTICLES.map((p, idx) => (
            <span
              key={idx}
              className="weather-rain absolute top-0 rounded-full"
              style={
                {
                  left: `${(p.left * 1.12) % 108}%`,
                  width: "1.5px",
                  height: `${14 + (p.size % 10) * 2}px`,
                  opacity: 0.22 + (p.variant * 0.12),
                  background:
                    "linear-gradient(180deg, transparent, rgba(147, 197, 253, 0.85))",
                  "--dur": `${0.85 + (idx % 5) * 0.18}s`,
                  "--delay": `${(p.delay / 5).toFixed(2)}s`,
                } as React.CSSProperties
              }
            />
          ))}
        </>
      )}

      {/* Spring Sakura Petals */}
      {effect === "petals" &&
        PETAL_PARTICLES.map((p, idx) => (
          <span
            key={idx}
            className="weather-petal absolute top-0"
            style={
              {
                left: `${p.left}%`,
                width: `${p.size + 4}px`,
                height: `${Math.round((p.size + 4) * 0.65)}px`,
                opacity: p.opacity,
                backgroundColor: PETAL_COLORS[p.variant],
                borderRadius: "75% 15% 75% 15%",
                "--dur": `${p.duration + 2}s`,
                "--delay": `${p.delay}s`,
                "--drift": `${p.drift + 24}px`,
              } as React.CSSProperties
            }
          />
        ))}

      {/* Autumn Maple Leaves */}
      {effect === "leaves" &&
        LEAF_PARTICLES.map((p, idx) => (
          <span
            key={idx}
            className="weather-leaf absolute top-0"
            style={
              {
                left: `${p.left}%`,
                width: `${p.size + 5}px`,
                height: `${p.size + 2}px`,
                opacity: p.opacity * 0.85,
                backgroundColor: LEAF_COLORS[p.variant],
                borderRadius: "80% 0% 80% 0%",
                "--dur": `${p.duration + 3}s`,
                "--delay": `${p.delay}s`,
                "--drift": `${p.drift + 20}px`,
              } as React.CSSProperties
            }
          />
        ))}

      {/* Sunny Summer Warm Glow + Floating Sun Motes */}
      {effect === "sunbeams" && (
        <>
          <div
            className="absolute -right-24 -top-24 h-80 w-80 rounded-full blur-3xl"
            style={{
              background:
                "radial-gradient(circle, rgba(251, 191, 36, 0.22) 0%, rgba(251, 191, 36, 0) 70%)",
            }}
          />
          {SUN_MOTES.map((p, idx) => (
            <span
              key={idx}
              className="weather-sun-mote absolute rounded-full"
              style={
                {
                  left: `${p.left}%`,
                  top: `${p.top}%`,
                  width: `${p.size + 2}px`,
                  height: `${p.size + 2}px`,
                  backgroundColor: p.variant === 0 ? "#FBBF24" : "#FDE68A",
                  boxShadow: "0 0 10px rgba(251, 191, 36, 0.45)",
                  "--dur": `${5 + (idx % 5) * 1.4}s`,
                  "--delay": `${p.delay}s`,
                } as React.CSSProperties
              }
            />
          ))}
        </>
      )}

      {/* Christmas Eve: Soft Snow + Festive Twinkle Lights */}
      {effect === "christmas" && (
        <>
          <div
            className="absolute inset-x-0 top-0 h-28 opacity-40"
            style={{
              background:
                "radial-gradient(ellipse at top, rgba(252, 211, 77, 0.14), transparent 70%)",
            }}
          />
          {SNOW_PARTICLES.slice(0, 26).map((p, idx) => (
            <span
              key={`snow-${idx}`}
              className="weather-snow absolute top-0 rounded-full"
              style={
                {
                  left: `${p.left}%`,
                  width: `${Math.max(3, p.size - 1)}px`,
                  height: `${Math.max(3, p.size - 1)}px`,
                  opacity: p.opacity * 0.9,
                  backgroundColor: "#FFFDF7",
                  boxShadow: "0 0 6px rgba(255, 253, 247, 0.55)",
                  "--dur": `${p.duration + 1}s`,
                  "--delay": `${p.delay}s`,
                  "--drift": `${p.drift}px`,
                } as React.CSSProperties
              }
            />
          ))}
          {TWINKLE_PARTICLES.map((p, idx) => (
            <span
              key={`twinkle-${idx}`}
              className="weather-twinkle absolute rounded-full"
              style={
                {
                  left: `${p.left}%`,
                  top: `${((p.top ?? 10) % 34) + 2}%`,
                  width: `${Math.min(6, p.size)}px`,
                  height: `${Math.min(6, p.size)}px`,
                  backgroundColor: TWINKLE_COLORS[p.variant],
                  boxShadow: `0 0 10px ${TWINKLE_COLORS[p.variant]}`,
                  "--dur": `${2.4 + (idx % 4) * 0.8}s`,
                  "--delay": `${p.delay}s`,
                } as React.CSSProperties
              }
            />
          ))}
        </>
      )}
    </div>
  );
}

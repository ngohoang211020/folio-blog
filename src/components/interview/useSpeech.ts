"use client";

import { useCallback, useEffect, useRef, useState } from "react";

const RATE_KEY = "folio-interview-rate";
const VOICE_KEY = "folio-interview-voice";

/** Turns Markdown into text that sounds reasonable when read aloud. */
export function toSpeakableText(markdown: string): string {
  return markdown
    .replace(/```[\s\S]*?```/g, " (code sample omitted) ")
    .replace(/`([^`]+)`/g, "$1")
    .replace(/!\[[^\]]*\]\([^)]*\)/g, " ")
    .replace(/\[([^\]]+)\]\([^)]*\)/g, "$1")
    .replace(/^\s*\|.*\|\s*$/gm, " ")
    .replace(/^>\s*\[!\w+\]\s*$/gm, " ")
    .replace(/^#{1,6}\s+(.*)$/gm, "$1.")
    .replace(/[*_~>#]+/g, " ")
    .replace(/\bO\(([^)]+)\)/g, "big O of $1")
    .replace(/\s+/g, " ")
    .trim();
}

/**
 * macOS/iOS ship joke & legacy formant voices that sound very robotic;
 * hide them from the picker entirely.
 */
const NOVELTY_VOICES =
  /\b(Albert|Bad News|Bahh|Bells|Boing|Bubbles|Cellos|Good News|Jester|Organ|Superstar|Trinoids|Whisper|Wobble|Zarvox|Fred|Junior|Ralph|Kathy|Grandma|Grandpa|Rocko|Shelley|Sandy|Flo|Eddy|Reed|Hysterical|Deranged|Pipe Organ)\b/i;

/**
 * Higher = more natural. Neural/online voices (Edge "… Online (Natural)",
 * Chrome "Google US English") and macOS downloadable Premium/Enhanced/Siri
 * voices sound far less robotic than the compact defaults.
 */
export function voiceScore(v: SpeechSynthesisVoice): number {
  const n = v.name;
  let score = 0;
  if (/natural|neural/i.test(n)) score += 60;
  if (/premium/i.test(n)) score += 55;
  if (/siri/i.test(n)) score += 45;
  if (/enhanced/i.test(n)) score += 40;
  if (/online/i.test(n)) score += 20;
  if (/^google/i.test(n)) score += 30;
  if (/\b(Ava|Zoe|Evan|Nathan|Allison|Samantha|Tom|Susan|Serena|Daniel|Karen|Moira|Aria|Jenny|Guy|Emma|Andrew|Brian)\b/.test(n)) score += 8;
  const lang = v.lang.toLowerCase();
  if (lang === "en-us") score += 6;
  else if (lang === "en-gb") score += 4;
  else if (lang === "en-au" || lang === "en-ie") score += 2;
  if (/compact/i.test(n)) score -= 20;
  return score;
}

export function isNaturalVoice(v: SpeechSynthesisVoice): boolean {
  return voiceScore(v) >= 40;
}

/** Splits long text into sentence chunks; Chrome stops utterances after ~15s otherwise. */
function chunkText(text: string, max = 220): string[] {
  const sentences = text.match(/[^.!?]+[.!?]*\s*/g) ?? [text];
  const chunks: string[] = [];
  let current = "";
  for (const s of sentences) {
    if ((current + s).length > max && current) {
      chunks.push(current.trim());
      current = "";
    }
    current += s;
  }
  if (current.trim()) chunks.push(current.trim());
  return chunks;
}

export interface SpeechControls {
  supported: boolean;
  speakingId: string | null;
  rate: number;
  setRate: (rate: number) => void;
  voices: SpeechSynthesisVoice[];
  voiceUri: string;
  setVoiceUri: (uri: string) => void;
  speak: (id: string, text: string, onEnd?: () => void) => void;
  /** True when at least one neural/premium voice is installed. */
  hasNaturalVoice: boolean;
  stop: () => void;
}

export function useSpeech(): SpeechControls {
  const [supported, setSupported] = useState(false);
  const [voices, setVoices] = useState<SpeechSynthesisVoice[]>([]);
  const [voiceUri, setVoiceUriState] = useState("");
  const [rate, setRateState] = useState(1);
  const [speakingId, setSpeakingId] = useState<string | null>(null);
  const runRef = useRef(0);

  useEffect(() => {
    if (typeof window === "undefined" || !("speechSynthesis" in window)) return;
    setSupported(true);
    try {
      const savedRate = Number(localStorage.getItem(RATE_KEY));
      if (savedRate >= 0.5 && savedRate <= 2) setRateState(savedRate);
      const savedVoice = localStorage.getItem(VOICE_KEY);
      if (savedVoice) setVoiceUriState(savedVoice);
    } catch {
      // ignore storage errors
    }
    const load = () => {
      const all = window.speechSynthesis.getVoices();
      const english = all.filter(
        (v) => v.lang.toLowerCase().startsWith("en") && !NOVELTY_VOICES.test(v.name)
      );
      const pool = english.length ? english : all;
      setVoices([...pool].sort((a, b) => voiceScore(b) - voiceScore(a)));
    };
    load();
    window.speechSynthesis.addEventListener("voiceschanged", load);
    return () => {
      window.speechSynthesis.removeEventListener("voiceschanged", load);
      window.speechSynthesis.cancel();
    };
  }, []);

  const stop = useCallback(() => {
    runRef.current += 1;
    if (typeof window !== "undefined" && "speechSynthesis" in window) {
      window.speechSynthesis.cancel();
    }
    setSpeakingId(null);
  }, []);

  const speak = useCallback(
    (id: string, text: string, onEnd?: () => void) => {
      if (!supported) return;
      const synth = window.speechSynthesis;
      synth.cancel();
      const run = ++runRef.current;
      const chunks = chunkText(text);
      if (!chunks.length) return;
      // voices are pre-sorted best-first, so voices[0] is the most natural available
      const voice = voices.find((v) => v.voiceURI === voiceUri) ?? voices[0];
      setSpeakingId(id);
      chunks.forEach((chunk, idx) => {
        const u = new SpeechSynthesisUtterance(chunk);
        if (voice) {
          u.voice = voice;
          u.lang = voice.lang;
        } else {
          u.lang = "en-US";
        }
        u.rate = rate;
        if (idx === chunks.length - 1) {
          u.onend = () => {
            if (runRef.current !== run) return;
            setSpeakingId(null);
            onEnd?.();
          };
        }
        u.onerror = () => {
          if (runRef.current === run) setSpeakingId(null);
        };
        synth.speak(u);
      });
    },
    [supported, voices, voiceUri, rate]
  );

  const setRate = useCallback((next: number) => {
    setRateState(next);
    try {
      localStorage.setItem(RATE_KEY, String(next));
    } catch {
      // ignore
    }
  }, []);

  const setVoiceUri = useCallback((uri: string) => {
    setVoiceUriState(uri);
    try {
      localStorage.setItem(VOICE_KEY, uri);
    } catch {
      // ignore
    }
  }, []);

  const hasNaturalVoice = voices.some(isNaturalVoice);

  return {
    supported,
    speakingId,
    rate,
    setRate,
    voices,
    voiceUri,
    setVoiceUri,
    speak,
    stop,
    hasNaturalVoice,
  };
}

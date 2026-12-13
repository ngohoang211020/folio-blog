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
      const english = all.filter((v) => v.lang.toLowerCase().startsWith("en"));
      setVoices(english.length ? english : all);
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
      const voice =
        voices.find((v) => v.voiceURI === voiceUri) ??
        voices.find((v) => v.lang === "en-US") ??
        voices[0];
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

  return { supported, speakingId, rate, setRate, voices, voiceUri, setVoiceUri, speak, stop };
}

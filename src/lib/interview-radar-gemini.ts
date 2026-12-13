import { z } from "zod";
import { getCfEnvVar } from "./cf-env";
import {
  QuestionSchema,
  SYSTEM_PROMPT,
  buildUserContent,
  toDraft,
  type AiQuestionInput,
  type AiQuestionResult,
} from "./interview-radar-ai";

/**
 * Gemini provider for the Interview Radar (GEMINI_API_KEY).
 * Plain REST call to the Gemini API `generateContent` endpoint with a JSON
 * response schema; the reply is validated with the same Zod schema as Claude's.
 * Model override: GEMINI_MODEL (default gemini-3.8-flash).
 */

const DEFAULT_GEMINI_MODEL = "gemini-3.8-flash";
const ENDPOINT = "https://generativelanguage.googleapis.com/v1beta/models";

interface GeminiResponse {
  candidates?: Array<{
    finishReason?: string;
    content?: { parts?: Array<{ text?: string; thought?: boolean }> };
  }>;
  promptFeedback?: { blockReason?: string };
  error?: { code?: number; message?: string; status?: string };
}

export async function generateInterviewQuestionWithGemini(
  input: AiQuestionInput
): Promise<AiQuestionResult> {
  const apiKey = await getCfEnvVar("GEMINI_API_KEY");
  if (!apiKey) return null;
  const model = (await getCfEnvVar("GEMINI_MODEL")) ?? DEFAULT_GEMINI_MODEL;
  if (!/^[a-z0-9.\-]+$/i.test(model)) {
    console.error("[Interview Radar] Invalid GEMINI_MODEL");
    return null;
  }

  const body = {
    systemInstruction: { parts: [{ text: SYSTEM_PROMPT }] },
    contents: [{ role: "user", parts: [{ text: buildUserContent(input) }] }],
    generationConfig: {
      responseMimeType: "application/json",
      responseJsonSchema: z.toJSONSchema(QuestionSchema),
      maxOutputTokens: 8192,
      thinkingConfig: { thinkingLevel: "medium" },
    },
  };

  try {
    const res = await fetch(`${ENDPOINT}/${model}:generateContent`, {
      method: "POST",
      headers: { "Content-Type": "application/json", "x-goog-api-key": apiKey },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(120_000),
    });
    const data = (await res.json().catch(() => ({}))) as GeminiResponse;
    if (!res.ok) {
      console.error(
        `[Interview Radar] Gemini API error ${res.status}: ${data.error?.message ?? res.statusText}`
      );
      return null;
    }
    if (data.promptFeedback?.blockReason) return null;
    const text = (data.candidates?.[0]?.content?.parts ?? [])
      .filter((p) => !p.thought && typeof p.text === "string")
      .map((p) => p.text)
      .join("");
    if (!text) return null;
    const parsed = QuestionSchema.safeParse(JSON.parse(text));
    if (!parsed.success) {
      console.error("[Interview Radar] Gemini reply did not match the schema");
      return null;
    }
    return toDraft(parsed.data);
  } catch (error) {
    console.error("[Interview Radar] Gemini call failed:", error);
    return null;
  }
}

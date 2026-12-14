---
title: "Practical AI & LLM Engineering (Part 4): AI Agents, Tool Calling, Evals & Serving"
excerpt: "Engineering reliable AI agents (ReAct loop & structured tools), evaluating non-deterministic outputs (RAG Triad & LLM-as-a-Judge), and vLLM/quantization."
category: "ai"
tags:
  - ai-agents
  - tool-calling
  - llm-evals
  - vllm
status: "published"
series: "Practical AI & LLM Engineering"
part: 4
createdAt: "2026-12-03T09:30:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** An **AI Agent** is an LLM plus typed tool definitions, running inside a loop with a limit (`Thought -> Tool Call -> Observation`). Treat prompts and retrieval like production code. Before each release, check it against **golden evaluation datasets** and strict schema validation.

## Agent Execution Loop & Guardrails

```mermaid
flowchart LR
    Goal["User Goal"] --> Model["LLM Planner"]
    Model -->|"Typed Function Call"| Tool["Sanitized Tool (Search / SQL / API)"]
    Tool -->|Observation| Model
    Model -->|"Done (Step <= MaxIters)"| Final["Verified Output"]
```

- **Bound Iterations & Permissions**: Put a cap on tool turns (`max_steps = 8`). Use read-only DB and API tokens by default. Before any destructive write action, ask a human to confirm it.

## Systematic LLM & RAG Evaluation

- **The RAG Triad**: Measure three things. (1) **Context Relevance**: did retrieval fetch the right facts? (2) **Faithfulness / Groundedness**: did the LLM stay strictly with the retrieved chunks, without making things up (hallucinating)? (3) **Answer Relevance**: does the answer actually address the question?
- **LLM-as-a-Judge + Golden Sets**: Keep a curated set of 100+ inputs with reference criteria. Run automated scoring in CI every time you change prompts, chunk sizes, or models.

## Prompting vs RAG vs Fine-Tuning vs Serving

1. Start with **Prompting + Structured Output**. It lets you iterate the fastest.
2. Use **RAG** for knowledge that is fresh, private, or needs citations.
3. Use **Fine-tuning (LoRA/SFT)** only for a consistent domain tone, a fixed format, or better efficiency on a special task. Do not use it to memorize facts that change often.
4. **Serving**: For self-hosted open-weights models, use **vLLM** or **SGLang** (PagedAttention + continuous batching). Add **FP8/AWQ quantization** to get the most throughput from your GPUs.

## Recommended Sources

- [Hugging Face — Agents Course & smolagents](https://huggingface.co/learn/agents-course/unit0/introduction)
- [Google Gemini API — Function Calling & Evaluations](https://ai.google.dev/gemini-api/docs/function-calling)

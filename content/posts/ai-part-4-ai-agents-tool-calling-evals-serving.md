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
> **TL;DR:** An **AI Agent** pairs an LLM with typed tool definitions inside a bounded loop (`Thought -> Tool Call -> Observation`). Treat prompts and retrieval like production code: gate releases with **golden evaluation datasets** and strict schema validation.

## Agent Execution Loop & Guardrails

```mermaid
flowchart LR
    Goal["User Goal"] --> Model["LLM Planner"]
    Model -->|"Typed Function Call"| Tool["Sanitized Tool (Search / SQL / API)"]
    Tool -->|Observation| Model
    Model -->|"Done (Step <= MaxIters)"| Final["Verified Output"]
```

- **Bound Iterations & Permissions**: Cap max tool turns (`max_steps = 8`), use read-only DB/API tokens by default, and require explicit human confirmation before destructive write actions.

## Systematic LLM & RAG Evaluation

- **The RAG Triad**: Measure (1) **Context Relevance** (did retrieval fetch the right facts?), (2) **Faithfulness / Groundedness** (did the LLM stick strictly to retrieved chunks without hallucinating?), and (3) **Answer Relevance**.
- **LLM-as-a-Judge + Golden Sets**: Maintain 100+ curated inputs with reference criteria and run automated scoring in CI whenever you swap prompts, chunk sizes, or models.

## Prompting vs RAG vs Fine-Tuning vs Serving

1. **Prompting + Structured Output** first (fastest iteration).
2. **RAG** for fresh, private, or citable external knowledge.
3. **Fine-tuning (LoRA/SFT)** only for consistent domain tone, format, or specialized task efficiency—not memorizing fast-changing facts.
4. **Serving**: Self-hosted open-weights models use **vLLM** / **SGLang** (PagedAttention + continuous batching) and **FP8/AWQ quantization** to maximize GPU throughput.

## Recommended Sources

- [Hugging Face — Agents Course & smolagents](https://huggingface.co/learn/agents-course/unit0/introduction)
- [Google Gemini API — Function Calling & Evaluations](https://ai.google.dev/gemini-api/docs/function-calling)

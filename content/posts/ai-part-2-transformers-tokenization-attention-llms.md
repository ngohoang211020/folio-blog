---
title: "Practical AI & LLM Engineering (Part 2): Tokenization, Transformers & LLM Inference"
excerpt: "How BPE tokenization splits text, why Encoder vs Decoder Transformers differ, and how temperature, top-p, and KV-cache control LLM generation."
category: "ai"
tags:
  - transformers
  - llm
  - tokenization
  - attention
status: "published"
series: "Practical AI & LLM Engineering"
part: 2
createdAt: "2026-12-03T09:10:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** LLMs convert text into subword **tokens** (BPE), apply parallel **self-attention** over context windows, and sample the next token autoregressively using a **KV-cache** and temperature/top-p decoding.

## Tokenization & Model Architectures

- **Subword Tokenization (BPE / WordPiece)**: Models never read raw characters or full words—they map frequent subword chunks to integer IDs (~3–4 English characters per token). Counting tokens accurately matters for context limits and cost!
- **Encoder vs Decoder vs Encoder-Decoder**:
  - **Encoders** (`BERT`, embedding models): Bidirectional attention -> ideal for semantic embeddings, classification, reranking.
  - **Decoders** (`Llama`, `Gemini`, `GPT`): Causal left-to-right attention -> ideal for text/code generation and reasoning.

```mermaid
flowchart LR
    Prompt["Prompt Text"] --> Tok["BPE Tokenizer -> Token IDs"]
    Tok --> Prefill["Prefill Phase (Parallel Matrix Compute + Fill KV-Cache)"]
    Prefill --> Decode["Decode Loop (Sample 1 Token -> Append KV-Cache -> Repeat)"]
```

## Decoding Controls & KV-Cache

- **Temperature**: `0.0` (greedy/deterministic, best for structured JSON/SQL extraction) vs `0.7+` (more creative sampling).
- **Prefill vs Decode**: Processing the prompt (**prefill**) is compute-bound; generating tokens one-by-one (**decode**) is memory-bandwidth-bound by reading the **KV-Cache** (see [Transformer Self-Attention Math Explained](/posts/transformer-attention-math-explained)).

## Recommended Sources

- [Hugging Face NLP Course — Transformer Models](https://huggingface.co/learn/nlp-course/chapter1/1)
- [Google Gemini API Docs — Text Generation & Structured Outputs](https://ai.google.dev/gemini-api/docs)

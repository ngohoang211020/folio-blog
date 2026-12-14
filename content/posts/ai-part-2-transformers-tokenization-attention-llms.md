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
> **TL;DR:** LLMs turn text into subword **tokens** (BPE). They run parallel **self-attention** over the context window. Then they pick the next token one at a time (autoregressive generation), using a **KV-cache** and temperature/top-p decoding.

## Tokenization & Model Architectures

- **Subword Tokenization (BPE / WordPiece)**: Models never read raw characters or full words. Instead, they map common subword pieces to integer IDs. In English, one token is about 3 to 4 characters. Count tokens carefully. They set your context limit and your cost.
- **Encoder vs Decoder vs Encoder-Decoder**:
  - **Encoders** (`BERT`, embedding models): They use bidirectional attention (each token sees both sides). Great for semantic embeddings, classification, and reranking.
  - **Decoders** (`Llama`, `Gemini`, `GPT`): They use causal, left-to-right attention. Great for text and code generation, and for reasoning.

```mermaid
flowchart LR
    Prompt["Prompt Text"] --> Tok["BPE Tokenizer -> Token IDs"]
    Tok --> Prefill["Prefill Phase (Parallel Matrix Compute + Fill KV-Cache)"]
    Prefill --> Decode["Decode Loop (Sample 1 Token -> Append KV-Cache -> Repeat)"]
```

## Decoding Controls & KV-Cache

- **Temperature**: A value of `0.0` means greedy, deterministic output. It is best for extracting structured JSON or SQL. `0.7+` gives more creative sampling.
- **Prefill vs Decode**: The model works in two phases. Reading the prompt (**prefill**) is limited by compute. Generating tokens one by one (**decode**) is limited by memory bandwidth, because each step must read the **KV-Cache** (see [Transformer Self-Attention Math Explained](/posts/transformer-attention-math-explained)).

## Recommended Sources

- [Hugging Face NLP Course — Transformer Models](https://huggingface.co/learn/nlp-course/chapter1/1)
- [Google Gemini API Docs — Text Generation & Structured Outputs](https://ai.google.dev/gemini-api/docs)

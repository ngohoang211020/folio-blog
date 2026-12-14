---
title: "Practical AI & LLM Engineering (Part 3): Production RAG (Chunking, Hybrid Search & Reranking)"
excerpt: "Building accurate Retrieval-Augmented Generation: recursive chunking, pgvector/HNSW indexing, hybrid BM25 + vector search, and cross-encoder reranking."
category: "ai"
tags:
  - rag
  - vector-search
  - pgvector
  - reranking
status: "published"
series: "Practical AI & LLM Engineering"
part: 3
createdAt: "2026-12-03T09:20:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** A simple, single pass of vector similarity often misses exact error codes and product IDs. So we combine three things before we prompt the LLM: **structure-aware chunking**, **Hybrid Search (BM25 + Dense Vector via RRF)**, and a **Cross-Encoder Reranker**.

## End-to-End Production RAG Pipeline

1. **Chunking with Overlap**: Split documents at natural boundaries, like headings and paragraphs. A good size is 300 to 600 tokens, with 10 to 15% overlap between chunks. Attach source metadata to each chunk (`doc_id`, `section`, `acl_tenant_id`).
2. **Hybrid Retrieval (`BM25 + HNSW Vector`)**: Dense embeddings are good at synonyms. BM25 keyword search is good at exact terms and acronyms (`HTTP 429`, `ERR_CONNECTION_REFUSED`, SKU IDs). You get two ranked lists, and you merge them with **Reciprocal Rank Fusion (RRF)**.
3. **Two-Stage Reranking**: First, get the top 50 results quickly with hybrid search. Then run a **Cross-Encoder reranker** (for example, BGE-Reranker). It is slower but much more accurate. It picks the best 5 chunks for the LLM context.

```mermaid
flowchart LR
    Query["User Query"] --> Dense["Dense Vector Search (HNSW / pgvector)"]
    Query --> Sparse["Lexical Search (BM25 / Postgres tsvector)"]
    Dense --> RRF["Reciprocal Rank Fusion (Top 50)"]
    Sparse --> RRF
    RRF --> Rerank["Cross-Encoder Reranker (Top 5)"]
    Rerank --> LLM["Grounded LLM Generation + Citations"]
```

## PostgreSQL `pgvector` Hybrid Query Sketch

```sql
CREATE INDEX idx_chunks_hnsw ON doc_chunks USING hnsw (embedding vector_cosine_ops);
CREATE INDEX idx_chunks_fts  ON doc_chunks USING gin (to_tsvector('english', content));
```

## Key Pitfalls & Takeaways

- **Enforce Tenant ACLs *inside* retrieval queries** (`WHERE tenant_id = $1`). Never filter after generation. By then, the model has already seen data that the user should not see.

## Recommended Sources

- [Google Cloud — Grounding & RAG Architectures](https://cloud.google.com/use-cases/retrieval-augmented-generation)
- [Hugging Face — Advanced RAG & Reranking Cookbooks](https://huggingface.co/learn/cookbook/index)

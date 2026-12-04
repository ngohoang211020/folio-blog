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
> **TL;DR:** Naive single-pass vector similarity misses exact error codes and product IDs. Combine **structure-aware chunking**, **Hybrid Search (BM25 + Dense Vector via RRF)**, and a **Cross-Encoder Reranker** before prompting the LLM.

## End-to-End Production RAG Pipeline

1. **Chunking with Overlap**: Split documents along semantic boundaries (headings/paragraphs, e.g., 300–600 tokens with 10–15% overlap) and attach source metadata (`doc_id`, `section`, `acl_tenant_id`).
2. **Hybrid Retrieval (`BM25 + HNSW Vector`)**: Dense embeddings capture synonyms; BM25 lexical search nails exact acronyms (`HTTP 429`, `ERR_CONNECTION_REFUSED`, SKU IDs). Merge both ranked lists via **Reciprocal Rank Fusion (RRF)**.
3. **Two-Stage Reranking**: Retrieve top-50 fast via hybrid search, then run a slower, much more accurate **Cross-Encoder reranker** (e.g., BGE-Reranker) to pick the best top-5 chunks for the LLM context.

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

- **Enforce Tenant ACLs *inside* retrieval queries** (`WHERE tenant_id = $1`), never after generation!

## Recommended Sources

- [Google Cloud — Grounding & RAG Architectures](https://cloud.google.com/use-cases/retrieval-augmented-generation)
- [Hugging Face — Advanced RAG & Reranking Cookbooks](https://huggingface.co/learn/cookbook/index)

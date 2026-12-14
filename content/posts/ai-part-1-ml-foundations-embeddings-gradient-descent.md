---
title: "Practical AI & LLM Engineering (Part 1): ML Foundations, Embeddings & Cosine Similarity"
excerpt: "Core ML ideas from the Google ML Crash Course: lowering loss, the bias-variance trade-off, dense vector embeddings, and cosine similarity search."
category: "ai"
tags:
  - machine-learning
  - embeddings
  - cosine-similarity
  - vectors
status: "published"
series: "Practical AI & LLM Engineering"
part: 1
createdAt: "2026-12-03T09:00:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Machine learning lowers a loss with gradient descent. At the same time, you balance **bias** (underfitting) against **variance** (overfitting). **Embeddings** turn meaning into dense vectors, and we compare them with **cosine similarity**.

## Supervised Learning & Bias-Variance

- **Loss & Gradient Descent**: A model makes an objective (the loss) as small as possible, like Cross-Entropy for classification or MSE for regression. It moves the weights a small step against the gradient ($\theta \leftarrow \theta - \eta \nabla L(\theta)$).
- **Overfitting vs Underfitting**: Say training accuracy is high but validation accuracy is poor. That is **high variance (overfitting)**. You fix it with more data, regularization, or dropout. Now say accuracy is poor on both. That is **high bias (underfitting)**. You fix it with more model capacity or better features.

```mermaid
flowchart LR
    Text["Text Chunk: 'Java Virtual Threads'"] --> Emb["Embedding Model"]
    Emb --> Vec["Dense Vector [0.14, -0.82, ...]"]
    Vec --> Sim["Cosine Similarity (A . B) / (||A|| ||B||)"]
```

## Semantic Embeddings & Cosine Similarity

Keyword TF-IDF matching only looks at shared words. Embedding models place phrases with similar meaning close together in $\mathbb{R}^d$ vector space. For example, "JVM lightweight thread" and "Project Loom" end up near each other, even with no words in common:

$$
\cos(\theta) = \frac{A \cdot B}{\|A\|\,\|B\|}
$$

```python
import numpy as np

def cosine_similarity(a: np.ndarray, b: np.ndarray) -> float:
    return float(np.dot(a, b) / (np.linalg.norm(a) * np.linalg.norm(b)))
```

## Recommended Sources

- [Google Machine Learning Crash Course](https://developers.google.com/machine-learning/crash-course)
- [Hugging Face — Getting Started With Embeddings](https://huggingface.co/blog/getting-started-with-embeddings)

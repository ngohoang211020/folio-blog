---
title: "Practical AI & LLM Engineering (Part 1): ML Foundations, Embeddings & Cosine Similarity"
excerpt: "Essential ML intuition from Google ML Crash Course: loss optimization, bias-variance trade-off, dense vector embeddings, and cosine similarity search."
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
> **TL;DR:** Machine learning minimizes loss via gradient descent while balancing **bias** (underfitting) vs **variance** (overfitting); **embeddings** encode semantic meaning as dense vectors compared via **cosine similarity**.

## Supervised Learning & Bias-Variance

- **Loss & Gradient Descent**: Models minimize an objective (e.g., Cross-Entropy for classification, MSE for regression) by nudging weights opposite the gradient ($\theta \leftarrow \theta - \eta \nabla L(\theta)$).
- **Overfitting vs Underfitting**: High training accuracy + poor validation accuracy = **high variance (overfitting)** -> fix with more data, regularization, or dropout. Poor accuracy on both = **high bias (underfitting)** -> increase model capacity or better features.

```mermaid
flowchart LR
    Text["Text Chunk: 'Java Virtual Threads'"] --> Emb["Embedding Model"]
    Emb --> Vec["Dense Vector [0.14, -0.82, ...]"]
    Vec --> Sim["Cosine Similarity (A . B) / (||A|| ||B||)"]
```

## Semantic Embeddings & Cosine Similarity

Unlike keyword TF-IDF matching, embedding models map semantically similar phrases ("JVM lightweight thread" and "Project Loom") close together in $\mathbb{R}^d$ vector space:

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

---
title: "Transformer Self-Attention Math Explained: From QKV Matrices to KV-Cache"
excerpt: "We build scaled dot-product attention step by step, see why the √d_k scaling factor stops softmax saturation, and look at how LLM inference uses a KV-cache."
category: "ai"
tags:
  - ai
  - transformers
  - llm
  - deep-learning
status: "published"
createdAt: "2026-11-10T16:00:00.000Z"
updatedAt: "2026-11-12T09:00:00.000Z"
---

Modern Large Language Models are built on the Transformer decoder block. Its core building block is **Multi-Head Self-Attention**. RNNs process tokens one after another. Attention works differently. It compares all tokens with each other in parallel, to find how they relate in context.

## Scaled Dot-Product Attention

We start with three matrices. The query matrix is $Q \in \mathbb{R}^{n \times d_k}$. The key matrix is $K \in \mathbb{R}^{n \times d_k}$. And the value matrix is $V \in \mathbb{R}^{n \times d_v}$. Attention is then:

$$
\text{Attention}(Q, K, V) = \text{softmax}\!\left(\frac{Q K^\top}{\sqrt{d_k}} + M\right) V
$$

Why do we divide by $\sqrt{d_k}$? Say the parts of $q$ and $k$ are independent random variables. Each has mean $0$ and variance $1$. Then their dot product $q \cdot k = \sum_{i=1}^{d_k} q_i k_i$ has variance $d_k$. That gets big when the head dimension is large. If we divide by $\sqrt{d_k}$, the variance goes back to 1. So the softmax gradients do not vanish for large head dimensions.

## Causal Masking & Autoregressive KV-Cache Flow

```mermaid
flowchart LR
    Tokens[Input Tokens X] --> Proj["Linear Projections<br/>Q = XWq, K = XWk, V = XWv"]
    Proj --> KVCache[(KV Cache<br/>Past Keys & Values)]
    Proj --> MatMul["Scaled Dot-Product<br/>softmax(QKᵀ / √dk + Mask)"]
    KVCache --> MatMul
    MatMul --> Out[Weighted Sum × V]
    Out --> FFN[SwiGLU Feed-Forward]
```

## Minimal PyTorch Multi-Head Causal Attention

```python
import math
import torch
import torch.nn as nn
import torch.nn.functional as F


class CausalSelfAttention(nn.Module):
    def __init__(self, d_model: int, n_heads: int) -> None:
        super().__init__()
        assert d_model % n_heads == 0
        self.n_heads = n_heads
        self.d_head = d_model // n_heads
        self.qkv = nn.Linear(d_model, 3 * d_model, bias=False)
        self.out_proj = nn.Linear(d_model, d_model, bias=False)

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        bsz, seq_len, d_model = x.shape
        qkv = self.qkv(x).view(bsz, seq_len, 3, self.n_heads, self.d_head)
        q, k, v = qkv.unbind(dim=2)
        q, k, v = (t.transpose(1, 2) for t in (q, k, v))

        scores = (q @ k.transpose(-2, -1)) / math.sqrt(self.d_head)
        mask = torch.triu(torch.ones(seq_len, seq_len, device=x.device), diagonal=1).bool()
        scores = scores.masked_fill(mask, float("-inf"))

        attn = F.softmax(scores, dim=-1)
        out = (attn @ v).transpose(1, 2).contiguous().view(bsz, seq_len, d_model)
        return self.out_proj(out)
```

> [!NOTE]
> When the model generates one token at a time, we can cache the earlier $K$ and $V$ tensors. This cuts the attention compute for each step from $O(n^2)$ down to $O(n)$ per generated token. As a result, memory bandwidth becomes the main bottleneck when you serve LLMs.

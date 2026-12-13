-- Auto-generated Folio D1 Seed (idempotent)

INSERT OR IGNORE INTO categories (slug, name, description, color, icon, sort_order) VALUES ('backend', 'Backend', 'APIs, microservices, rate limiting, messaging, and server architecture.', '#059669', 'server', 0);
INSERT OR IGNORE INTO categories (slug, name, description, color, icon, sort_order) VALUES ('frontend', 'Frontend', 'React, Next.js, rendering internals, state management, and web performance.', '#2563EB', 'layout', 1);
INSERT OR IGNORE INTO categories (slug, name, description, color, icon, sort_order) VALUES ('devops', 'DevOps', 'CI/CD pipelines, containers, observability, and deployment automation.', '#EA580C', 'container', 2);
INSERT OR IGNORE INTO categories (slug, name, description, color, icon, sort_order) VALUES ('network', 'Network', 'TCP/IP, HTTP/3, DNS, load balancing, CNI, and packet flow analysis.', '#0891B2', 'network', 3);
INSERT OR IGNORE INTO categories (slug, name, description, color, icon, sort_order) VALUES ('infra', 'Infra', 'Kubernetes, Terraform, cloud architecture, and high-availability systems.', '#4F46E5', 'cloud', 4);
INSERT OR IGNORE INTO categories (slug, name, description, color, icon, sort_order) VALUES ('ai', 'AI', 'LLMs, transformers, attention mechanisms, RAG, and inference systems.', '#9333EA', 'sparkles', 5);
INSERT OR IGNORE INTO categories (slug, name, description, color, icon, sort_order) VALUES ('java', 'Java', 'JVM internals, garbage collection, virtual threads, Spring, and concurrency.', '#DC2626', 'coffee', 6);
INSERT OR IGNORE INTO categories (slug, name, description, color, icon, sort_order) VALUES ('database', 'Database', 'Storage engines, B-Trees, LSM-Trees, transactions, indexing, and sharding.', '#0D9488', 'database', 7);
INSERT OR IGNORE INTO categories (slug, name, description, color, icon, sort_order) VALUES ('data-structures', 'Data Structures', 'Trees, tries, bloom filters, skip lists, graphs, and memory layouts.', '#D97706', 'binary', 8);
INSERT OR IGNORE INTO categories (slug, name, description, color, icon, sort_order) VALUES ('algorithms', 'Algorithms', 'Graph traversal, dynamic programming, consensus, and complexity analysis.', '#BE185D', 'git-branch', 9);
INSERT OR IGNORE INTO categories (slug, name, description, color, icon, sort_order) VALUES ('system-design', 'System Design', 'Large-scale distributed architectures, caching, partitioning, and trade-offs.', '#334155', 'blocks', 10);
INSERT OR IGNORE INTO categories (slug, name, description, color, icon, sort_order) VALUES ('english', 'English', 'Vocabulary, grammar, IELTS, reading books, and language learning notes.', '#0284C7', 'languages', 11);

INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('a-bootiful-podcast-vaadins-leif-astrand-and-marcus-hellberg', 'A Bootiful Podcast: Vaadin''s Leif Åstrand and Marcus Hellberg', 'Hi, Spring fans! At Vaadin Create 2026 in Barcelona, this episode captures a fast-paced, highly energized conversation with Vaadin''s Leif Åstrand and Marcus Hellberg about the futu', 'java', '["radar"]', NULL, 'published', '2026-12-04T08:37:55.749Z', '2026-12-04T08:37:55.749Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://spring.io/blog/2026/12/03/a-bootiful-podcast-vaadin', 'Spring Engineering Blog', 1, '> [!NOTE]
> **Source:** [Spring Engineering Blog](https://spring.io/blog/2026/12/03/a-bootiful-podcast-vaadin) · **Topic:** `Java` · **Published:** Dec 3, 2026 · **Author:** joshlong

## Overview

Hi, Spring fans! At Vaadin Create 2026 in Barcelona, this episode captures a fast-paced, highly energized conversation with Vaadin''s Leif Åstrand and Marcus Hellberg about the future of software development in the age of AI. From the conference floor to the airport gate, the discussion races through the biggest shifts happening right now: AI agents writing code, fixing bugs, and even collaborating through Slack like new teammates on the software team. The guests reveal how their “software factory” approach is transforming the way Vaadin builds products, with bots reproducing issues, opening pull requests, and sometimes shipping fixes in under an hour. They explore how AI is changing not just how software gets built, but what users expect software to do, as agents increasingly become the primary users of applications. The conversation also dives into Vaadin’s new stateless architecture, d

## Key Metadata

- **Focus Area:** Java
- **Detected Tags:** `Java`
- **Origin Link:** [Read full article on Spring Engineering Blog](https://spring.io/blog/2026/12/03/a-bootiful-podcast-vaadin)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ai-coding-agents-on-amazon-ec2-mac-how-cognition-scales-devin-for-macos', 'AI coding agents on Amazon EC2 Mac: How Cognition scales Devin for macOS', 'Cognition gave its AI software engineer, Devin, a cloud Mac. Each Devin session gets a fresh macOS VM on Amazon EC2 Mac bare metal hosts, so Devin can build, run, and test iOS and', 'infra', '["radar","advanced (300)","amazon ec2 mac instances","compute","customer solutions"]', NULL, 'published', '2026-12-04T08:39:41.093Z', '2026-12-04T08:39:41.093Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://aws.amazon.com/blogs/architecture/ai-coding-agents-on-amazon-ec2-mac-how-cognition-scales-devin-for-macos/', 'AWS Architecture Blog', 1, '> [!NOTE]
> **Source:** [AWS Architecture Blog](https://aws.amazon.com/blogs/architecture/ai-coding-agents-on-amazon-ec2-mac-how-cognition-scales-devin-for-macos/) · **Topic:** `Infra` · **Published:** Nov 20, 2026 · **Author:** Adam Hesch

## Overview

Cognition gave its AI software engineer, Devin, a cloud Mac. Each Devin session gets a fresh macOS VM on Amazon EC2 Mac bare metal hosts, so Devin can build, run, and test iOS and macOS apps. Learn how Cognition built it with disk snapshots, a user-space network gateway, prepared guest images, and accessibility-based control.

## Key Metadata

- **Focus Area:** Infra
- **Detected Tags:** `advanced (300)`, `amazon ec2 mac instances`, `compute`, `customer solutions`
- **Origin Link:** [Read full article on AWS Architecture Blog](https://aws.amazon.com/blogs/architecture/ai-coding-agents-on-amazon-ec2-mac-how-cognition-scales-devin-for-macos/)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ai-part-1-ml-foundations-embeddings-gradient-descent', 'Practical AI & LLM Engineering (Part 1): ML Foundations, Embeddings & Cosine Similarity', 'Essential ML intuition from Google ML Crash Course: loss optimization, bias-variance trade-off, dense vector embeddings, and cosine similarity search.', 'ai', '["machine-learning","embeddings","cosine-similarity","vectors"]', NULL, 'published', '2026-12-03T09:00:00.000Z', '2026-12-04T13:30:00.000Z', 1, '["Diagram","Math","Code"]', 0, 'Practical AI & LLM Engineering', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Machine learning minimizes loss via gradient descent while balancing **bias** (underfitting) vs **variance** (overfitting); **embeddings** encode semantic meaning as dense vectors compared via **cosine similarity**.

## Supervised Learning & Bias-Variance

- **Loss & Gradient Descent**: Models minimize an objective (e.g., Cross-Entropy for classification, MSE for regression) by nudging weights opposite the gradient ($\theta \leftarrow \theta - \eta \nabla L(\theta)$).
- **Overfitting vs Underfitting**: High training accuracy + poor validation accuracy = **high variance (overfitting)** -> fix with more data, regularization, or dropout. Poor accuracy on both = **high bias (underfitting)** -> increase model capacity or better features.

```mermaid
flowchart LR
    Text["Text Chunk: ''Java Virtual Threads''"] --> Emb["Embedding Model"]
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
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ai-part-2-transformers-tokenization-attention-llms', 'Practical AI & LLM Engineering (Part 2): Tokenization, Transformers & LLM Inference', 'How BPE tokenization splits text, why Encoder vs Decoder Transformers differ, and how temperature, top-p, and KV-cache control LLM generation.', 'ai', '["transformers","llm","tokenization","attention"]', NULL, 'published', '2026-12-03T09:10:00.000Z', '2026-12-04T13:30:00.000Z', 1, '["Diagram","Code"]', 0, 'Practical AI & LLM Engineering', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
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
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ai-part-3-production-rag-chunking-hybrid-search-reranking', 'Practical AI & LLM Engineering (Part 3): Production RAG (Chunking, Hybrid Search & Reranking)', 'Building accurate Retrieval-Augmented Generation: recursive chunking, pgvector/HNSW indexing, hybrid BM25 + vector search, and cross-encoder reranking.', 'ai', '["rag","vector-search","pgvector","reranking"]', NULL, 'published', '2026-12-03T09:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Practical AI & LLM Engineering', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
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
CREATE INDEX idx_chunks_fts  ON doc_chunks USING gin (to_tsvector(''english'', content));
```

## Key Pitfalls & Takeaways

- **Enforce Tenant ACLs *inside* retrieval queries** (`WHERE tenant_id = $1`), never after generation!

## Recommended Sources

- [Google Cloud — Grounding & RAG Architectures](https://cloud.google.com/use-cases/retrieval-augmented-generation)
- [Hugging Face — Advanced RAG & Reranking Cookbooks](https://huggingface.co/learn/cookbook/index)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ai-part-4-ai-agents-tool-calling-evals-serving', 'Practical AI & LLM Engineering (Part 4): AI Agents, Tool Calling, Evals & Serving', 'Engineering reliable AI agents (ReAct loop & structured tools), evaluating non-deterministic outputs (RAG Triad & LLM-as-a-Judge), and vLLM/quantization.', 'ai', '["ai-agents","tool-calling","llm-evals","vllm"]', NULL, 'published', '2026-12-03T09:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Practical AI & LLM Engineering', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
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
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('algo-part-1-complexity-sorting-binary-search-sliding-window', 'Algorithms & LeetCode Patterns (Part 1): Big-O, Sorting, Binary Search & Sliding Window', 'Asymptotic complexity rules, MergeSort vs QuickSort vs TimSort, Binary Search on Answer, and O(n) variable Sliding Window patterns.', 'algorithms', '["big-o","sorting","binary-search","sliding-window","leetcode"]', NULL, 'published', '2026-12-03T02:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Algorithms & LeetCode Patterns', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Master Big-O bounds to pick algorithms before coding: Binary Search halves monotonic search spaces in $O(\log n)$, and Sliding Window collapses nested subarray loops into $O(n)$.

## Big-O, Sorting & Two Essential $O(\log n)$ / $O(n)$ Patterns

- **Sorting Trade-offs**: **MergeSort** guarantees worst-case $O(n \log n)$ and stability ($O(n)$ extra space); **QuickSort** averages $O(n \log n)$ in-place ($O(n^2)$ worst without randomized pivot); Java''s `Arrays.sort(Object[])` uses **TimSort** (hybrid Merge + Insertion sort tuned for partially ordered real-world data).
- **Binary Search on Answer**: Whenever a predicate `canComplete(mid)` is monotonic (`false, false, true, true`), binary search over the answer space `[low, high]` even when no array is sorted!
- **Sliding Window**: Expand `right` to include elements; shrink `left` while the window violates a constraint.

```mermaid
flowchart TD
    Prob["Array / Substring Problem"] --> Mono{"Monotonic Predicate or Sorted?"}
    Mono -- Yes --> BS["Binary Search O(log n)"]
    Mono -- No --> Contig{"Contiguous Subarray Constraint?"}
    Contig -- Yes --> SW["Sliding Window O(n)"]
    Contig -- No --> Sort["Sort + Two Pointers O(n log n)"]
```

## Practical Java Pattern: Binary Search on Answer + Sliding Window

```java
// Binary Search on Answer: minimum eating speed (Koko Eating Bananas)
public int minEatingSpeed(int[] piles, int h) {
    int lo = 1, hi = Arrays.stream(piles).max().orElse(1);
    while (lo < hi) {
        int mid = lo + (hi - lo) / 2;
        long hours = 0;
        for (int p : piles) hours += (p + mid - 1L) / mid;
        if (hours <= h) hi = mid;
        else lo = mid + 1;
    }
    return lo;
}

// Variable Sliding Window: Longest Substring Without Repeating Characters
public int lengthOfLongestSubstring(String s) {
    Map<Character, Integer> lastSeen = new HashMap<>();
    int left = 0, best = 0;
    for (int right = 0; right < s.length(); right++) {
        char c = s.charAt(right);
        if (lastSeen.containsKey(c)) {
            left = Math.max(left, lastSeen.get(c) + 1);
        }
        lastSeen.put(c, right);
        best = Math.max(best, right - left + 1);
    }
    return best;
}
```

## Must-Practice Problems & Pitfalls

- **Pitfall:** `(lo + hi) / 2` can overflow 32-bit `int`—always write `lo + (hi - lo) / 2`.
- **LeetCode / NeetCode Classics:** *Binary Search*, *Koko Eating Bananas*, *Search in Rotated Sorted Array*, *Best Time to Buy and Sell Stock*, *Longest Repeating Character Replacement*, *Minimum Window Substring*.

## Recommended Sources

- [GeeksforGeeks — Searching & Sorting Algorithms](https://www.geeksforgeeks.org/sorting-algorithms/)
- [LeetCode — Binary Search & Sliding Window Study Plans](https://leetcode.com/studyplan/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('algo-part-2-two-pointers-recursion-backtracking-greedy', 'Algorithms & LeetCode Patterns (Part 2): Two Pointers, Backtracking & Greedy', 'Sorted two-pointer convergence, recursion decision trees with pruning (Backtracking), and greedy local-choice proofs for interviews.', 'algorithms', '["two-pointers","backtracking","greedy","recursion","leetcode"]', NULL, 'published', '2026-12-03T02:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Algorithms & LeetCode Patterns', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Two Pointers eliminates extra hash memory on sorted inputs; Backtracking explores decision trees cleanly (`choose -> explore -> unchoose`); Greedy works only when local choices preserve global optimality.

## Pattern Intuition

- **Two Pointers**: Place pointers at opposite ends (`left = 0, right = n - 1`) or same direction (`slow`, `fast`) to eliminate inner loops (`3Sum` drops from $O(n^3)$ to $O(n^2)$).
- **Backtracking**: DFS over a choice space where invalid branches are pruned early. Complexity is typically exponential ($O(2^n)$ for subsets, $O(n!)$ for permutations).
- **Greedy**: Pick the best immediate step without backtracking. Always verify the **greedy choice property**—if local greed can trap you (like Coin Change with coins `[1, 3, 4]` for target `6`), you need **Dynamic Programming** instead!

```mermaid
flowchart TD
    Root["Backtracking Node (Current Path)"] --> Choose["1. Choose Candidate"]
    Choose --> Recurse["2. Recurse Deeper"]
    Recurse --> Undo["3. Undo Choice (Backtrack)"]
    Undo --> Next["Try Next Candidate"]
```

## Practical Java Pattern: Backtracking Template (Subsets / Combinations)

```java
public List<List<Integer>> subsets(int[] nums) {
    List<List<Integer>> result = new ArrayList<>();
    backtrack(0, nums, new ArrayList<>(), result);
    return result;
}

private void backtrack(int idx, int[] nums, List<Integer> path, List<List<Integer>> out) {
    out.add(new ArrayList<>(path)); // snapshot current path!
    for (int i = idx; i < nums.length; i++) {
        path.add(nums[i]);
        backtrack(i + 1, nums, path, out);
        path.remove(path.size() - 1);
    }
}
```

## Must-Practice Problems & Pitfalls

- **Pitfall:** Adding `out.add(path)` instead of `out.add(new ArrayList<>(path))` saves a mutable reference that ends up empty!
- **LeetCode / NeetCode Classics:** *3Sum*, *Container With Most Water*, *Subsets*, *Combination Sum*, *Permutations*, *N-Queens*, *Maximum Subarray (Kadane''s)*, *Jump Game*, *Merge Intervals*.

## Recommended Sources

- [GeeksforGeeks — Backtracking & Greedy Algorithms](https://www.geeksforgeeks.org/backtracking-algorithms/)
- [LeetCode — Backtracking Tag](https://leetcode.com/tag/backtracking/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('algo-part-3-graph-algorithms-bfs-dfs-toposort-dijkstra-mst', 'Algorithms & LeetCode Patterns (Part 3): Graph BFS, DFS, Topo Sort, Dijkstra & MST', 'Unweighted shortest paths with BFS, grid DFS, Kahn''s topological sort for DAG dependencies, Dijkstra for weighted paths, and Kruskal''s MST.', 'algorithms', '["graph-algorithms","bfs","dfs","dijkstra","topological-sort","leetcode"]', NULL, 'published', '2026-12-03T02:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Algorithms & LeetCode Patterns', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Use BFS for unweighted shortest paths, DFS for connectivity/cycles, Kahn''s algorithm for DAG scheduling, and Dijkstra ($O((V+E)\log V)$) for non-negative weighted graphs.

## Selecting the Right Graph Algorithm

| Problem Goal | Algorithm | Complexity | Core Condition |
| :--- | :--- | :--- | :--- |
| **Connected components / Grid islands** | DFS or BFS | $O(V + E)$ | Mark `visited` when **enqueuing** in BFS |
| **Shortest path (unweighted)** | BFS | $O(V + E)$ | Level-order guarantees fewest hops |
| **Dependency order (DAG)** | Kahn''s Topological Sort | $O(V + E)$ | Queue nodes with `inDegree == 0`; detects cycles |
| **Shortest path (weighted >= 0)** | Dijkstra (Min-Heap) | $O((V + E)\log V)$ | **Fails on negative edges** (use Bellman-Ford) |
| **Minimum Spanning Tree (MST)** | Kruskal''s (Sort + DSU) | $O(E \log E)$ | Connects all nodes with minimum total edge weight |

```mermaid
flowchart LR
    Start["Graph Shortest Path?"] --> Weighted{"Edge Weights?"}
    Weighted -- "All Equal (Unweighted)" --> BFS["BFS Queue O(V + E)"]
    Weighted -- "Non-Negative Weights" --> Dijk["Dijkstra Min-Heap O((V+E) log V)"]
    Weighted -- "Negative Weights Allowed" --> BF["Bellman-Ford O(V * E)"]
```

## Practical Java Pattern: Kahn''s Topological Sort (Course Schedule)

```java
public boolean canFinishCourses(int n, int[][] prerequisites) {
    List<List<Integer>> adj = new ArrayList<>();
    for (int i = 0; i < n; i++) adj.add(new ArrayList<>());
    int[] inDegree = new int[n];

    for (int[] edge : prerequisites) {
        adj.get(edge[1]).add(edge[0]);
        inDegree[edge[0]]++;
    }

    Queue<Integer> q = new ArrayDeque<>();
    for (int i = 0; i < n; i++) if (inDegree[i] == 0) q.offer(i);

    int visited = 0;
    while (!q.isEmpty()) {
        int u = q.poll();
        visited++;
        for (int v : adj.get(u)) {
            if (--inDegree[v] == 0) q.offer(v);
        }
    }
    return visited == n; // false => cycle exists
}
```

## Must-Practice Problems & Pitfalls

- **Pitfall:** Marking BFS nodes visited on *pop* instead of *enqueue* pushes duplicates into the queue and triggers Time Limit Exceeded (TLE).
- **LeetCode / NeetCode Classics:** *Number of Islands*, *Rotting Oranges*, *Course Schedule I & II*, *Word Ladder*, *Network Delay Time*, *Min Cost to Connect All Points*.

## Recommended Sources

- [GeeksforGeeks — Graph Algorithms](https://www.geeksforgeeks.org/graph-data-structure-and-algorithms/)
- [LeetCode — Graph Patterns](https://leetcode.com/tag/topological-sort/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('algo-part-4-dynamic-programming-patterns', 'Algorithms & LeetCode Patterns (Part 4): Dynamic Programming (1D, 2D, Knapsack & LCS)', 'From recursive memoization to bottom-up tabulation: mastering 1D DP, 0/1 vs Unbounded Knapsack, Longest Common Subsequence, and LIS.', 'algorithms', '["dynamic-programming","knapsack","memoization","leetcode"]', NULL, 'published', '2026-12-03T02:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Algorithms & LeetCode Patterns', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Dynamic Programming applies whenever a problem has **overlapping subproblems** and **optimal substructure**. Define the state `dp[...]`, the recurrence transition, and base cases before writing a single loop.

## Top-Down Memoization vs Bottom-Up Tabulation

Every DP problem boils down to 3 questions:
1. **State**: What variables uniquely identify a subproblem? (e.g., `dp[i]` = min coins for amount `i`).
2. **Recurrence**: How does `dp[state]` transition from smaller states?
3. **Loop Direction**: In **0/1 Knapsack** (use each item at most once) iterate capacity **backwards** (`w = W..item`); in **Unbounded Knapsack** (*Coin Change*) iterate **forwards** (`w = item..W`).

```mermaid
flowchart LR
    Rec["1. Write Brute-Force Recursion"] --> Memo["2. Add Memo Cache (Top-Down)"]
    Memo --> Tab["3. Convert to Iterative Table (Bottom-Up)"]
    Tab --> Space["4. Compress 2D -> 1D Rolling Array"]
```

## Core DP Pattern Matrix

| Pattern | Typical State | Time / Space | Representative LeetCode |
| :--- | :--- | :--- | :--- |
| **1D Linear DP** | `dp[i]` | $O(n)$ / $O(1)$ compressed | *Climbing Stairs*, *House Robber*, *Decode Ways* |
| **Unbounded Knapsack** | `dp[amount]` | $O(n \cdot A)$ / $O(A)$ | *Coin Change*, *Coin Change II* |
| **0/1 Knapsack** | `dp[i][sum]` | $O(n \cdot S)$ / $O(S)$ | *Partition Equal Subset Sum*, *Target Sum* |
| **2D String / Grid DP** | `dp[i][j]` | $O(m \cdot n)$ | *Unique Paths*, *Longest Common Subsequence*, *Edit Distance* |
| **LIS** | Patience sorting + Binary Search | $O(n \log n)$ | *Longest Increasing Subsequence* |

## Practical Java Pattern: 1D Space-Optimized Coin Change & Edit Distance

```java
// Unbounded Knapsack: minimum coins to make amount
public int coinChange(int[] coins, int amount) {
    int[] dp = new int[amount + 1];
    Arrays.fill(dp, amount + 1);
    dp[0] = 0;

    for (int a = 1; a <= amount; a++) {
        for (int coin : coins) {
            if (coin <= a) {
                dp[a] = Math.min(dp[a], 1 + dp[a - coin]);
            }
        }
    }
    return dp[amount] > amount ? -1 : dp[amount];
}
```

## Must-Practice Problems & Pitfalls

- **Pitfall:** Initializing `dp` with `Integer.MAX_VALUE` and adding `+ 1` causes integer overflow to `Integer.MIN_VALUE`; use `amount + 1` as sentinel infinity.
- **LeetCode / NeetCode Classics:** *House Robber*, *Coin Change*, *Partition Equal Subset Sum*, *Longest Common Subsequence*, *Edit Distance*, *Longest Increasing Subsequence*.

## Recommended Sources

- [GeeksforGeeks — Dynamic Programming Guide](https://www.geeksforgeeks.org/dynamic-programming/)
- [LeetCode — Dynamic Programming Study Plan](https://leetcode.com/studyplan/dynamic-programming/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('always-solvable-puzzle-levels-generate-the-solution-first', 'Always-solvable puzzle levels: generate the solution first', 'Random level generators have one classic failure: they produce a level that cannot be solved. For a...', 'algorithms', '["radar","gamedev","javascript","algorithms","showdev"]', NULL, 'published', '2026-12-04T08:37:57.093Z', '2026-12-04T08:37:57.093Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://dev.to/caelum_63008e24a76d670305/always-solvable-puzzle-levels-generate-the-solution-first-3cek', 'Dev.to · Algorithms & DS', 1, '> [!NOTE]
> **Source:** [Dev.to · Algorithms & DS](https://dev.to/caelum_63008e24a76d670305/always-solvable-puzzle-levels-generate-the-solution-first-3cek) · **Topic:** `Algorithms` · **Published:** Nov 28, 2026 · **Author:** Caelum

## Overview

Random level generators have one classic failure: they produce a level that cannot be solved. For a...

## Key Metadata

- **Focus Area:** Algorithms
- **Detected Tags:** `gamedev`, `javascript`, `algorithms`, `showdev`
- **Origin Link:** [Read full article on Dev.to · Algorithms & DS](https://dev.to/caelum_63008e24a76d670305/always-solvable-puzzle-levels-generate-the-solution-first-3cek)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('application-communication-part-1-rest-grpc-sync-async', 'Application-to-Application Communication (Part 1): Sync vs Async, REST & gRPC for Java Engineers', 'A senior Java backend guide to microservices communication fundamentals: IPC vs inter-service calls, synchronous vs asynchronous trade-offs, Spring Boot REST clients, and gRPC with Protobuf.', 'backend', '["microservices","rest","grpc","spring-boot","java","distributed-systems"]', NULL, 'published', '2026-12-04T09:00:00.000Z', '2026-12-04T09:00:00.000Z', 13, '["Diagram","Math","Code"]', 1, 'Application-to-Application Communication', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **Series: Application-to-Application Communication in Distributed Systems**
> - **Part 1 (Current):** [Sync vs Async, REST APIs & gRPC](/posts/application-communication-part-1-rest-grpc-sync-async)
> - **Part 2:** [RabbitMQ, Apache Kafka & Alternative Channels](/posts/application-communication-part-2-rabbitmq-kafka-messaging)
> - **Part 3:** [Reliability, Idempotency, Outbox, Saga, CQRS & Event Sourcing](/posts/application-communication-part-3-reliability-outbox-saga-cqrs)
> - **Part 4:** [Real-World E-Commerce Architecture, Decision Matrix & 20 Senior Interview Q&As](/posts/application-communication-part-4-ecommerce-architecture-interviews)

**Suggested URL slug:** `/posts/application-communication-part-1-rest-grpc-sync-async`  
**Meta description:** Master application-to-application communication in Java microservices. Compare synchronous vs asynchronous patterns, REST (RestTemplate, WebClient, `@HttpExchange`), and gRPC with Protocol Buffers.

---

When a monolith splits into independent deployable services, in-memory method calls vanish and are replaced by network boundaries. Every call between two applications can now stall, time out, arrive out of order, or be delivered twice. Designing those boundaries well is the difference between a resilient platform and a distributed monolith that collapses whenever one dependency slows down.

This 4-part series covers the full spectrum of **application-to-application communication** from a Senior Java / Spring Boot engineering perspective. In **Part 1**, we examine communication fundamentals, synchronous vs asynchronous models, REST over HTTP, and gRPC over HTTP/2.

---

## Chapter 1: Introduction to Application-to-Application Communication

### What Is Application-to-Application Communication?

Application-to-application communication is the mechanism by which independent software processes exchange state, commands, or domain events across process or machine boundaries. In modern backend engineering, applications communicate to:

1. **Read remote state** (e.g., Order Service fetches customer tier or pricing rules).
2. **Trigger remote actions** (e.g., Order Service asks Payment Service to authorize a card).
3. **Broadcast domain facts** (e.g., Payment Service announces `PAYMENT_CAPTURED` so Inventory, Accounting, and Notification can react independently).
4. **Integrate across organizational boundaries** (e.g., receiving Stripe webhooks or exchanging SFTP settlement files with a clearing bank).

### Monolithic vs Distributed Architecture & IPC vs Inter-Service Calls

In a **modular monolith**, modules run inside the same JVM process. Calling `paymentService.charge(orderId)` passes object references on the heap and stack in nanoseconds, shares a single ACID database transaction, and relies on compiler-checked Java interfaces.

In a **distributed microservices architecture**, each service runs in its own OS process (typically inside separate containers or Kubernetes pods) with its own memory space and database:

- **Inter-Process Communication (IPC)** usually refers to processes on the **same host** communicating via Unix domain sockets, shared memory, pipes, or localhost loopback.
- **Inter-Service Communication** spans **separate hosts over a network**, introducing serialization overhead, DNS/service discovery, TLS handshakes, packet loss, partial failures, and independent deployment lifecycles.

### Taxonomy: Protocols, Styles, Frameworks & Brokers

Senior engineers avoid conflating distinct architectural layers:

| Layer | Examples | Responsibility |
| :--- | :--- | :--- |
| **Transport / Network Protocol** | TCP, UDP, QUIC, HTTP/1.1, HTTP/2, AMQP 0-9-1 | Framing bytes, multiplexing, TLS, flow control |
| **Architectural Style** | REST, Event-Driven Architecture (EDA), CQRS | Resource constraints, decoupling principles, data flow |
| **RPC Framework** | gRPC, Apache Dubbo | Code generation, typed stubs, binary serialization |
| **Message Broker / Streaming** | RabbitMQ, Apache Kafka | Buffering, routing, durable logs, consumer decoupling |

### E-Commerce Running Example

Throughout this series, we will anchor concepts on an e-commerce checkout platform composed of four core services:

- **Order Service**: Owns order lifecycle (`PENDING`, `CONFIRMED`, `CANCELLED`).
- **Payment Service**: Authorizes and captures charges via external PSPs.
- **Inventory Service**: Reserves and deducts SKU stock.
- **Notification Service**: Sends order emails, SMS, and push alerts.

```mermaid
flowchart LR
    Client["Client / Web App"] -->|HTTPS REST| Gateway["API Gateway"]
    Gateway -->|REST / HTTP| Order["Order Service"]
    Order -->|"Sync: gRPC / REST"| Inventory["Inventory Service"]
    Order -->|"Async Event: Kafka"| Broker["Event Broker (Kafka / RabbitMQ)"]
    Broker -->|Consume| Payment["Payment Service"]
    Broker -->|Consume| Notification["Notification Service"]
```

Notice how a real architecture rarely uses a single mechanism everywhere: edge clients speak HTTP/JSON to the gateway, latency-sensitive internal lookups may use gRPC or REST, and cross-domain side effects (payments, notifications) flow asynchronously through a broker.

---

## Chapter 2: Synchronous vs Asynchronous Communication

### Synchronous Communication

In **synchronous communication**, the caller sends a request and expects an immediate response before advancing the current logical workflow.

- **Request-Response Model**: Client sends `POST /payments/authorize` and waits for `200 OK` or an error.
- **Blocking vs Non-Blocking I/O**:
  - **Blocking** (`RestTemplate`, traditional Servlet thread-per-request): the OS/JVM thread waits idly on the socket until bytes return (though Java 21 **Virtual Threads** unmount blocked virtual threads from OS carrier threads, making blocking code far cheaper — see [Java Virtual Threads Deep Dive](/posts/java-virtual-threads-deep-dive)).
  - **Non-Blocking** (`WebClient` on Netty Reactor): an event loop thread registers a callback/reactive pipeline (`Mono`/`Flux`) and handles other sockets while waiting.
  - Even with non-blocking I/O or Virtual Threads, **workflow-level temporal coupling still exists**: if the downstream service is down or slow, the caller''s request still stalls or fails.

#### Latency & Availability Coupling

Suppose Order Service synchronously calls Payment Service, Inventory Service, and Fraud Service sequentially during checkout. End-to-end latency becomes the sum of all tail latencies, and total system availability multiplies across every synchronous dependency:

$$
A_{\text{total}} = \prod_{i=1}^{n} A_i
$$

If each of 4 services in a synchronous chain has $99.9\%$ uptime, combined availability drops to $0.999^4 \approx 99.60\%$ — more than **4× the monthly downtime budget** of a single service. Worse, if Fraud Service pauses for 10 seconds under GC pressure without tight timeouts, upstream connection pools fill up and cause a **cascading failure** across the entire platform.

### Asynchronous Communication

In **asynchronous communication**, the producer emits a command or event to an intermediary (message queue or event stream) and returns once the broker acknowledges durability — without waiting for downstream consumers to finish processing.

- **Message-Driven (Command Queue)**: Point-to-point intent directed at a specific worker queue (e.g., `SendWelcomeEmail` via RabbitMQ).
- **Event-Driven Architecture (EDA)**: Producers broadcast immutable domain facts (`OrderCreated`) without knowing which services subscribe.
- **Eventual Consistency**: Order Service commits `PENDING` locally and returns `202 Accepted` immediately; Inventory and Payment update seconds (or milliseconds) later.
- **Decoupling & Fault Tolerance**: If Notification Service crashes for 15 minutes, orders continue flowing and queued events are processed once Notification recovers.

### Synchronous vs Asynchronous Order Flow

```mermaid
sequenceDiagram
    autonumber
    participant C as "Client"
    participant O as "Order Service"
    participant P as "Payment Service"
    participant I as "Inventory Service"
    participant B as "Message Broker"

    rect rgba(220, 38, 38, 0.08)
        Note over C,I: "Synchronous Chain (Tightly Coupled Latency & Availability)"
        C->>O: "POST /orders"
        O->>I: "Reserve Stock (Wait)"
        I-->>O: "200 OK"
        O->>P: "Charge Card (Wait)"
        P-->>O: "200 OK"
        O-->>C: "201 Created"
    end

    rect rgba(5, 150, 105, 0.08)
        Note over C,B: "Asynchronous Flow (Temporally Decoupled)"
        C->>O: "POST /orders"
        O->>B: "Publish ORDER_CREATED"
        B-->>O: "Broker Ack"
        O-->>C: "202 Accepted (Order PENDING)"
        B-->>P: "Deliver to Payment Consumer"
        B-->>I: "Deliver to Inventory Consumer"
    end
```

> [!WARNING]
> Asynchronous communication does **not** magically eliminate failures or guarantee delivery. Brokers can become unreachable, messages can arrive twice, and consumer processing can fail mid-flight. You still need idempotency, Outbox, and Dead-Letter Queues (covered in [Part 3](/posts/application-communication-part-3-reliability-outbox-saga-cqrs)).

---

## Chapter 3: REST API (HTTP)

### Architectural Style vs Protocol

A common interview slip is calling REST a protocol. **HTTP** (`HTTP/1.1`, `HTTP/2`, `HTTP/3`) is the transport application protocol; **REST (Representational State Transfer)** is an **architectural style** defined by Roy Fielding built around stateless communication, uniform resource identifiers (URIs), standard verbs, cacheability, and layered systems.

### HTTP Anatomy, Methods & Status Codes

A robust REST API leverages HTTP semantics accurately instead of tunneling everything over `POST /doAction` returning `200 OK`:

| Method | Semantics | Safe? | Idempotent? | Typical Response Codes |
| :--- | :--- | :---: | :---: | :--- |
| `GET` | Retrieve resource representation | Yes | Yes | `200 OK`, `304 Not Modified`, `404 Not Found` |
| `POST` | Create sub-resource or trigger action | No | No | `201 Created` (`Location` header), `202 Accepted`, `409 Conflict` |
| `PUT` | Full replacement at known URI | No | Yes | `200 OK`, `204 No Content`, `404 Not Found` |
| `PATCH` | Partial resource update | No | Conditional | `200 OK`, `422 Unprocessable Content` |
| `DELETE` | Remove resource | No | Yes | `204 No Content`, `404 Not Found` |

Key status families:
- **`2xx`**: Success (`200`, `201`, `202` for async job acceptance, `204`).
- **`4xx`**: Client error — **do not retry** blindly (`400`, `401`, `403`, `404`, `409`, `422`, `429 Too Many Requests` with `Retry-After`).
- **`5xx`**: Server/transient failure — candidate for bounded retries with backoff (`502`, `503`, `504`).

### RESTful Design, Serialization & Security Essentials

1. **JSON Serialization**: In Spring Boot, Jackson serializes Java `record` types and DTOs to JSON. Always register `JavaTimeModule` (auto-configured in Spring Boot) and serialize timestamps in ISO-8601 UTC (`Instant`), never server-local `LocalDateTime`.
2. **Error Contracts**: Standardize errors with RFC 9457 (`ProblemDetail` built into Spring Framework 6 / Spring Boot 3) so consumers never parse ad-hoc error shapes.
3. **Authentication & Authorization**:
   - External/edge calls: OAuth 2.0 / OIDC Bearer JWTs validated by API Gateway or Spring Security Resource Server (`JwtDecoder`).
   - Internal service-to-service: Mutual TLS (**mTLS** via service mesh like Istio/Linkerd) plus scoped internal service tokens or propagated user claims.
4. **Resilience**: Never rely on infinite default HTTP client timeouts. Explicitly configure connect timeout, read/response timeout, bounded retries (only on idempotent operations), and a Circuit Breaker (e.g., Resilience4j).

### Java Spring Boot REST Examples

#### 1. Server Side: `@RestController` with `ProblemDetail`

```java
@RestController
@RequestMapping("/api/v1/orders")
public class OrderController {

    private final OrderService orderService;

    public OrderController(OrderService orderService) {
        this.orderService = orderService;
    }

    @GetMapping("/{orderId}")
    public ResponseEntity<OrderResponse> getOrder(@PathVariable UUID orderId) {
        return orderService.findById(orderId)
                .map(ResponseEntity::ok)
                .orElseThrow(() -> new OrderNotFoundException(orderId));
    }

    @PostMapping
    public ResponseEntity<OrderResponse> createOrder(
            @Valid @RequestBody CreateOrderRequest request,
            @RequestHeader("Idempotency-Key") String idempotencyKey) {
        OrderResponse created = orderService.createOrder(request, idempotencyKey);
        URI location = URI.create("/api/v1/orders/" + created.orderId());
        return ResponseEntity.created(location).body(created);
    }
}
```

#### 2. Client Option A: `RestTemplate` (Legacy Maintenance)

Spring places `RestTemplate` in maintenance mode, though you will still see it in older Spring Boot 2/3 codebases. Always attach explicit timeouts via `ClientHttpRequestFactory`:

```java
@Bean
public RestTemplate inventoryRestTemplate(RestTemplateBuilder builder) {
    return builder
            .rootUri("http://inventory-service:8080")
            .connectTimeout(Duration.ofSeconds(2))
            .readTimeout(Duration.ofSeconds(3))
            .build();
}
```

#### 3. Client Option B: `WebClient` (Reactive / Non-Blocking)

Built on Spring WebFlux and Reactor Netty, `WebClient` excels when composing concurrent downstream calls without holding platform threads:

```java
@Bean
public WebClient paymentWebClient(WebClient.Builder builder) {
    HttpClient httpClient = HttpClient.create()
            .option(ChannelOption.CONNECT_TIMEOUT_MILLIS, 2000)
            .responseTimeout(Duration.ofSeconds(3));

    return builder
            .baseUrl("http://payment-service:8080")
            .clientConnector(new ReactorClientHttpConnector(httpClient))
            .build();
}

public Mono<PaymentStatus> fetchPaymentStatus(WebClient client, UUID paymentId) {
    return client.get()
            .uri("/api/v1/payments/{id}", paymentId)
            .retrieve()
            .onStatus(HttpStatusCode::is5xxServerError,
                    resp -> Mono.error(new DownstreamUnavailableException("Payment 5xx")))
            .bodyToMono(PaymentStatus.class);
}
```

#### 4. Client Option C: Spring Declarative HTTP Interface (`@HttpExchange`) + `RestClient`

Introduced in Spring Framework 6 / Spring Boot 3.2+, declarative `@HttpExchange` interfaces paired with the modern synchronous `RestClient` (which works seamlessly with Java 21 Virtual Threads) give you Feign-like ergonomics without external Netflix dependencies:

```java
public interface InventoryHttpClient {

    @GetExchange("/api/v1/inventory/{sku}")
    StockView getStock(@PathVariable String sku);

    @PostExchange("/api/v1/inventory/reservations")
    ReservationResponse reserve(@RequestBody ReserveStockRequest request);
}

@Configuration
public class HttpClientConfig {

    @Bean
    public InventoryHttpClient inventoryHttpClient(RestClient.Builder builder) {
        SimpleClientHttpRequestFactory requestFactory = new SimpleClientHttpRequestFactory();
        requestFactory.setConnectTimeout(Duration.ofSeconds(2));
        requestFactory.setReadTimeout(Duration.ofSeconds(3));

        RestClient restClient = builder
                .baseUrl("http://inventory-service:8080")
                .requestFactory(requestFactory)
                .build();

        HttpServiceProxyFactory factory = HttpServiceProxyFactory
                .builderFor(RestClientAdapter.create(restClient))
                .build();
        return factory.createClient(InventoryHttpClient.class);
    }
}
```

### When to Choose REST & Its Limitations

**Use REST when:**
- Building public APIs, mobile/web BFFs, partner integrations, or CRUD resource APIs.
- Human readability, `curl`/Postman debugging, HTTP caching (`ETag`, `Cache-Control`), and universal tooling matter most.

**Limitations:**
- Text-based JSON parsing and verbose field repetition increase CPU and bandwidth cost on high-fanout internal hops.
- Over HTTP/1.1, head-of-line blocking and connection-per-request limits restrict multiplexing.
- Weak contract enforcement without extra OpenAPI/JSON Schema discipline (breaking field renames are discovered late at runtime).
- Awkward fit for bidirectional streaming or multi-service fan-out events.

---

## Chapter 4: gRPC

### What Is gRPC & Why Google Built It

**gRPC** is an open-source, high-performance **Remote Procedure Call (RPC) framework** created by Google (evolved from Google''s internal Stubby system) to connect polyglot microservices efficiently inside data centers and across edge/mobile links.

Rather than passing untyped JSON over HTTP/1.1, gRPC standardizes on two pillars:

1. **HTTP/2 Transport**: Single long-lived TCP connection multiplexing dozens of concurrent bidirectional streams, binary framing, header compression (HPACK), and native flow control.
2. **Protocol Buffers (Protobuf)**: Language-neutral Interface Definition Language (IDL) and compact binary wire format where field names are replaced on the wire by compact integer **field tags**.

### Strongly Typed `.proto` Contracts

In Protobuf, you define the service contract first. Field numbers (`= 1`, `= 2`) identify fields in the binary payload, enabling safe backward and forward compatibility as long as you never reuse retired field tags.

```protobuf
syntax = "proto3";

package com.folio.inventory.v1;

option java_multiple_files = true;
option java_package = "com.folio.inventory.grpc";

service InventoryService {
  rpc CheckStock (CheckStockRequest) returns (CheckStockResponse);
  rpc StreamStockUpdates (StockSubscription) returns (stream StockEvent);
}

message CheckStockRequest {
  string sku = 1;
  int32 requested_quantity = 2;
}

message CheckStockResponse {
  string sku = 1;
  bool available = 2;
  int32 remaining_quantity = 3;
}

message StockSubscription {
  repeated string skus = 1;
}

message StockEvent {
  string sku = 1;
  int32 new_quantity = 2;
  int64 updated_epoch_ms = 3;
}
```

### The 4 gRPC Communication Modes

Because HTTP/2 streams carry arbitrary sequences of DATA frames in either direction, gRPC natively supports four call shapes:

```mermaid
flowchart LR
    subgraph Modes["gRPC over HTTP/2 Stream Patterns"]
        direction TB
        U["Unary RPC: 1 Request -> 1 Response"]
        SS["Server Streaming: 1 Request -> Stream of Responses"]
        CS["Client Streaming: Stream of Requests -> 1 Response"]
        BD["Bidirectional Streaming: Independent Read/Write Streams"]
    end
```

1. **Unary RPC**: Classic request-response (`CheckStock`). Ideal for low-latency service lookups.
2. **Server Streaming**: Client sends one subscription (`StreamStockUpdates`), server pushes live stock deltas until canceled.
3. **Client Streaming**: Client uploads chunks or telemetry batches, server replies once at completion (`UploadAuditLogs`).
4. **Bidirectional Streaming**: Client and server send frames independently on the same stream (live chat, real-time pricing engines).

### Practical Java Spring Boot gRPC Example

Using the official Spring gRPC / `grpc-java` ecosystem (`io.grpc:grpc-stub`), the compiler generates `InventoryServiceGrpc.InventoryServiceImplBase` from the `.proto` file.

#### Server Implementation

```java
@Service
public class InventoryGrpcEndpoint extends InventoryServiceGrpc.InventoryServiceImplBase {

    private final InventoryRepository inventoryRepository;

    public InventoryGrpcEndpoint(InventoryRepository inventoryRepository) {
        this.inventoryRepository = inventoryRepository;
    }

    @Override
    public void checkStock(
            CheckStockRequest request,
            StreamObserver<CheckStockResponse> responseObserver) {
        int availableQty = inventoryRepository.findAvailableBySku(request.getSku());
        boolean enough = availableQty >= request.getRequestedQuantity();

        CheckStockResponse reply = CheckStockResponse.newBuilder()
                .setSku(request.getSku())
                .setAvailable(enough)
                .setRemainingQuantity(availableQty)
                .build();

        responseObserver.onNext(reply);
        responseObserver.onCompleted();
    }
}
```

#### Client Call with Explicit Deadline

Always set a **gRPC deadline** (`withDeadlineAfter`) on stubs so slow servers never tie up callers indefinitely:

```java
public CheckStockResponse verifyAvailability(String sku, int quantity) {
    CheckStockRequest req = CheckStockRequest.newBuilder()
            .setSku(sku)
            .setRequestedQuantity(quantity)
            .build();

    return inventoryBlockingStub
            .withDeadlineAfter(1500, TimeUnit.MILLISECONDS)
            .checkStock(req);
}
```

> [!TIP]
> Notice that gRPC uses **deadlines** (an absolute timestamp or remaining budget propagated across hops) rather than naive per-hop timeouts. If Service A starts with a 2-second deadline and spends 1.4 seconds before calling Service B, Service B automatically receives only 600ms remaining budget!

### REST vs gRPC Comparison

| Dimension | REST (HTTP + JSON) | gRPC (HTTP/2 + Protobuf) |
| :--- | :--- | :--- |
| **Underlying Mechanisms** | Commonly HTTP/1.1 or HTTP/2; text JSON payloads | HTTP/2 multiplexed binary streams; compact binary Protobuf encoding |
| **Serialization** | Human-readable JSON / XML | Binary Protocol Buffers (requires `.proto` schema) |
| **Payload Size** | Larger (repeated JSON keys, whitespace, stringified numbers) | Smaller (integer field tags + varint encoding) |
| **Streaming** | Limited (chunked HTTP or pair with SSE/WebSocket) | Native 4-mode streaming (Unary, Server, Client, Bi-di) |
| **Browser Compatibility** | Native in every browser (`fetch`, `curl`, proxies) | Requires **gRPC-Web** proxy (Envoy) because browsers do not expose raw HTTP/2 trailers |
| **Development Complexity** | Low setup; inspect payloads directly in DevTools | Higher setup: `.proto` build plugins, schema versioning, binary debugging tools (`grpcurl`) |
| **Best Use Cases** | Public APIs, frontend BFFs, partner webhooks, simple CRUD | Internal microservice meshes, polyglot RPC, low-latency streaming, mobile bandwidth optimization |

---

## Frequently Asked Questions (Part 1)

**Does switching from `RestTemplate` to `WebClient` remove synchronous coupling?**  
No. `WebClient` eliminates OS thread blocking inside the caller JVM, but the HTTP call is still **temporally coupled** at the business workflow level — if the payment service is down, checkout still fails.

**Can you use REST over HTTP/2?**  
Yes. HTTP/2 works with JSON REST APIs too, bringing header compression and connection multiplexing. However, REST still pays JSON serialization overhead and lacks gRPC''s generated `.proto` contracts and native bidirectional RPC semantics.

**Should every internal microservice switch from REST to gRPC?**  
Not necessarily. If your internal services are all Spring Boot handling moderate traffic, REST with `@HttpExchange` + Virtual Threads is simpler to debug and maintain. Introduce gRPC where strict cross-language contracts, streaming, or serialization efficiency justify `.proto` lifecycle management.

---

## Part 1 Key Decisions & Next Step

- Use **synchronous calls (REST or gRPC)** only when the caller genuinely needs an immediate result to proceed (e.g., querying current catalog price or validating auth).
- Choose **REST** for public/partner/browser-facing APIs and standard CRUD; choose **gRPC** for high-fanout internal RPC, streaming, and polyglot service contracts.
- **Next in Part 2:** When workflows should **not** wait for downstream services — deep dive into **RabbitMQ**, **Apache Kafka**, **WebSockets**, **SSE**, **Webhooks**, and **SFTP** in [Application-to-Application Communication (Part 2): RabbitMQ, Kafka & Messaging Channels](/posts/application-communication-part-2-rabbitmq-kafka-messaging).
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('application-communication-part-2-rabbitmq-kafka-messaging', 'Application-to-Application Communication (Part 2): RabbitMQ, Kafka & Messaging Channels', 'Deep dive into RabbitMQ message queues, Apache Kafka event streaming, an objective 10-point comparison, plus WebSockets, SSE, Webhooks, SFTP, and shared database pitfalls.', 'backend', '["rabbitmq","kafka","messaging","event-driven","spring-boot","websockets","webhooks"]', NULL, 'published', '2026-12-04T10:00:00.000Z', '2026-12-04T10:00:00.000Z', 12, '["Diagram","Code"]', 1, 'Application-to-Application Communication', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **Series: Application-to-Application Communication in Distributed Systems**
> - **Part 1:** [Sync vs Async, REST APIs & gRPC](/posts/application-communication-part-1-rest-grpc-sync-async)
> - **Part 2 (Current):** [RabbitMQ, Apache Kafka & Alternative Channels](/posts/application-communication-part-2-rabbitmq-kafka-messaging)
> - **Part 3:** [Reliability, Idempotency, Outbox, Saga, CQRS & Event Sourcing](/posts/application-communication-part-3-reliability-outbox-saga-cqrs)
> - **Part 4:** [Real-World E-Commerce Architecture, Decision Matrix & 20 Senior Interview Q&As](/posts/application-communication-part-4-ecommerce-architecture-interviews)

**Suggested URL slug:** `/posts/application-communication-part-2-rabbitmq-kafka-messaging`  
**Meta description:** Master asynchronous messaging in Java Spring Boot. Understand RabbitMQ exchanges and DLQs, Apache Kafka partitions and consumer groups, RabbitMQ vs Kafka trade-offs, WebSockets, SSE, Webhooks, and SFTP.

---

In [Part 1](/posts/application-communication-part-1-rest-grpc-sync-async), we saw how synchronous REST and gRPC calls couple service availability and tail latency. When an e-commerce checkout does not need immediate downstream completion—or when multiple domains must react independently to business events—asynchronous messaging becomes essential.

However, "use a message queue" is not a single architectural choice. **RabbitMQ** (a smart broker / message queue) and **Apache Kafka** (a distributed append-only event streaming log) are built on fundamentally different storage and consumption models. In **Part 2**, we dissect both systems alongside WebSockets, SSE, Webhooks, SFTP, and Shared Database anti-patterns.

---

## Chapter 5: Message Queue — RabbitMQ

### How a Message Broker Works

A **message broker** decouples producers from consumers by accepting messages, routing them into durable buffers, and pushing or delivering them to workers at a sustainable pace.

In **RabbitMQ** (typically speaking **AMQP 0-9-1**), producers **never publish directly to a queue**. They publish to an **Exchange**, which evaluates bindings and routing rules to place copies of the message into one or more **Queues**.

### The 4 RabbitMQ Exchange Types

1. **Direct Exchange**: Routes messages whose `routingKey` matches the binding key **exactly** (e.g., `payment.process`). Ideal for targeted worker queues.
2. **Topic Exchange**: Matches hierarchical dot-delimited routing keys with wildcards (`*` matches one word, `#` matches zero or more words). Example: `order.#` routes `order.created` and `order.cancelled.eu` to audit queues while `order.created` routes to billing.
3. **Fanout Exchange**: Broadcasts every incoming message to **all** bound queues, ignoring the routing key (e.g., invalidating local caches across pods or fanning out notifications).
4. **Headers Exchange**: Routes based on AMQP message header attributes (`x-match: all` or `any`) rather than routing keys—useful for multi-attribute routing metadata.

```mermaid
flowchart LR
    Prod["Order Service (Producer)"] -->|"key: order.created"| Ex["Topic Exchange (orders.exchange)"]
    Ex -->|"binding: order.created"| QPay["Queue: payment.process"]
    Ex -->|"binding: order.*"| QNotif["Queue: notification.email"]
    QPay -->|Deliver| PayWorker["Payment Consumer (Manual ACK)"]
    PayWorker -->|"NACK (requeue=false)"| DLX["Dead-Letter Exchange (orders.dlx)"]
    DLX --> DLQ["Dead-Letter Queue (payment.dlq)"]
```

### Reliability Mechanics: ACKs, Durability, Prefetch & DLQs

- **Durable Queues & Persistent Messages**: Declaring a queue `durable = true` ensures queue metadata survives broker restarts; setting message delivery mode to `PERSISTENT` writes payloads to disk (paired with quorum queues in clustered RabbitMQ for Raft-replicated durability).
- **Manual Acknowledgment (`AckMode.MANUAL`)**: Never use auto-ack for critical business work. With manual ack, if a consumer crashes mid-processing, RabbitMQ sees the closed channel and immediately redelivers the unacknowledged message to another worker.
- **Prefetch (`basicQos`) & Concurrency**: Setting `prefetch = 10` caps how many unacknowledged messages RabbitMQ pushes to one consumer simultaneously—preventing a single fast-pulling pod from hoarding thousands of jobs in RAM while sibling pods sit idle.
- **Retry Queues & Dead-Letter Queues (DLQ)**: When a message fails transiently, route it via a Dead-Letter Exchange (`x-dead-letter-exchange`) into a TTL wait queue that routes back after a delay (`5s`, `30s`), or send poison-pill messages to a **DLQ** for operator inspection.

### Java Spring Boot RabbitMQ Example

#### Topology Configuration

```java
@Configuration
public class RabbitTopologyConfig {

    public static final String ORDERS_EXCHANGE = "orders.topic.exchange";
    public static final String PAYMENT_QUEUE = "payment.process.queue";
    public static final String PAYMENT_DLX = "payment.dlx";
    public static final String PAYMENT_DLQ = "payment.process.dlq";

    @Bean
    public TopicExchange ordersExchange() {
        return ExchangeBuilder.topicExchange(ORDERS_EXCHANGE).durable(true).build();
    }

    @Bean
    public DirectExchange paymentDlx() {
        return ExchangeBuilder.directExchange(PAYMENT_DLX).durable(true).build();
    }

    @Bean
    public Queue paymentQueue() {
        return QueueBuilder.durable(PAYMENT_QUEUE)
                .quorum()
                .deadLetterExchange(PAYMENT_DLX)
                .deadLetterRoutingKey("payment.failed")
                .build();
    }

    @Bean
    public Queue paymentDlq() {
        return QueueBuilder.durable(PAYMENT_DLQ).quorum().build();
    }

    @Bean
    public Binding paymentBinding(Queue paymentQueue, TopicExchange ordersExchange) {
        return BindingBuilder.bind(paymentQueue).to(ordersExchange).with("order.created");
    }

    @Bean
    public Binding dlqBinding(Queue paymentDlq, DirectExchange paymentDlx) {
        return BindingBuilder.bind(paymentDlq).to(paymentDlx).with("payment.failed");
    }
}
```

#### Producer & Manual-Ack Consumer

```java
@Service
public class OrderMessagePublisher {

    private final RabbitTemplate rabbitTemplate;

    public OrderMessagePublisher(RabbitTemplate rabbitTemplate) {
        this.rabbitTemplate = rabbitTemplate;
    }

    public void dispatchOrderCreated(OrderCreatedEvent event) {
        rabbitTemplate.convertAndSend(
                RabbitTopologyConfig.ORDERS_EXCHANGE,
                "order.created",
                event,
                msg -> {
                    msg.getMessageProperties().setDeliveryMode(MessageDeliveryMode.PERSISTENT);
                    msg.getMessageProperties().setMessageId(event.eventId().toString());
                    return msg;
                });
    }
}

@Component
public class PaymentQueueConsumer {

    private final PaymentProcessor paymentProcessor;

    public PaymentQueueConsumer(PaymentProcessor paymentProcessor) {
        this.paymentProcessor = paymentProcessor;
    }

    @RabbitListener(
            queues = RabbitTopologyConfig.PAYMENT_QUEUE,
            ackMode = "MANUAL",
            concurrency = "3-10")
    public void onOrderCreated(
            OrderCreatedEvent event,
            Channel channel,
            @Header(AmqpHeaders.DELIVERY_TAG) long tag) throws IOException {
        try {
            paymentProcessor.charge(event);
            channel.basicAck(tag, false);
        } catch (TransientGatewayException ex) {
            // Requeue or route to delay retry exchange depending on retry header
            channel.basicNack(tag, false, true);
        } catch (InvalidCardException ex) {
            // Non-retryable business failure -> route straight to DLQ
            channel.basicReject(tag, false);
        }
    }
}
```

### Real-World RabbitMQ Scenarios

- **Transactional Emails & PDF Invoices**: Spiky traffic smooths out across background worker pools without slowing HTTP APIs.
- **Background Jobs & Web Scraping**: Fair dispatch (`prefetch=1`) distributes long-running jobs cleanly across heterogeneous workers.
- **Command-Style Payment & Fulfillment Tasks**: Complex routing by region, priority queue, or customer tier (`orders.vip.eu`).

---

## Chapter 6: Event Streaming — Apache Kafka

### What Apache Kafka Is

**Apache Kafka** is not a traditional queue that deletes a message once a consumer acknowledges it. Kafka is a **distributed, partitioned, append-only commit log** engineered for durable event streaming at high throughput.

### Core Kafka Architecture

```mermaid
flowchart LR
    Prod["Order Producer (key=customerId)"] --> P0["Topic: orders.events | Partition 0 [0,1,2,3]"]
    Prod --> P1["Topic: orders.events | Partition 1 [0,1,2]"]

    subgraph CG1["Consumer Group: payment-service (Reads all partitions)"]
        C1["Payment Instance 1"]
        C2["Payment Instance 2"]
    end

    subgraph CG2["Consumer Group: analytics-pipeline (Independent offsets)"]
        A1["ClickHouse Ingestor"]
    end

    P0 -->|Offset 3| C1
    P1 -->|Offset 2| C2
    P0 -->|Offset 1| A1
    P1 -->|Offset 0| A1
```

Key architectural building blocks:

- **Brokers & Cluster**: Kafka runs as a cluster of brokers coordinated via **KRaft** (Kafka Raft metadata mode, replacing legacy ZooKeeper).
- **Topic & Partitions**: A Topic (`orders.events`) is split into $N$ ordered, immutable **Partitions**. Each record receives a monotonically increasing **Offset** (`0, 1, 2, ...`) inside its partition.
- **Partitioning & Message Ordering**: Kafka guarantees **strict FIFO ordering only within a single partition**, not across an entire topic. Passing `orderId` or `customerId` as the record **key** routes all events for that entity to the same partition via hashing.
- **Consumer Groups**: A consumer group coordinates parallel consumption: **each partition is assigned to at most one consumer instance inside the same group**. Adding more consumer instances than partitions leaves extra instances idle; conversely, **different consumer groups** (`payment-service`, `analytics-pipeline`, `audit-log`) read the exact same stream independently at their own pace without competing.
- **Offsets & Event Replay**: Because Kafka retains events on disk according to **retention policies** (e.g., 7 days, size limits, or **log compaction** keeping the latest state per key), a bug fix or new microservice can reset offsets and **replay historical events** cleanly.
- **Replication & Durability**: Each partition has one **Leader** and $R-1$ **Followers**. Configuring `acks=all`, `enable.idempotence=true`, and broker/topic `min.insync.replicas=2` (with replication factor 3) ensures committed events survive single-broker crashes without data loss.

### Java Spring Boot Kafka Example

#### Producer (`KafkaTemplate`)

```java
@Service
public class OrderKafkaProducer {

    private final KafkaTemplate<String, OrderCreatedEvent> kafkaTemplate;

    public OrderKafkaProducer(KafkaTemplate<String, OrderCreatedEvent> kafkaTemplate) {
        this.kafkaTemplate = kafkaTemplate;
    }

    public CompletableFuture<SendResult<String, OrderCreatedEvent>> publish(OrderCreatedEvent event) {
        // Key by orderId so all lifecycle events for one order land on the same partition
        return kafkaTemplate.send("orders.events", event.orderId().toString(), event);
    }
}
```

Recommended Spring Boot `application.yml` producer/consumer reliability settings:

```yaml
spring:
  kafka:
    bootstrap-servers: kafka-1:9092,kafka-2:9092,kafka-3:9092
    producer:
      acks: all
      retries: 2147483647
      properties:
        enable.idempotence: true
        max.in.flight.requests.per.connection: 5
    consumer:
      group-id: inventory-service
      enable-auto-commit: false
      auto-offset-reset: earliest
    listener:
      ack-mode: manual_immediate
```

#### Consumer (`@KafkaListener` with Manual Offset Commit)

```java
@Component
public class InventoryKafkaConsumer {

    private final InventoryReservationService reservationService;

    public InventoryKafkaConsumer(InventoryReservationService reservationService) {
        this.reservationService = reservationService;
    }

    @KafkaListener(topics = "orders.events", groupId = "inventory-service", concurrency = "3")
    public void onOrderEvent(
            ConsumerRecord<String, OrderCreatedEvent> record,
            Acknowledgment ack) {
        OrderCreatedEvent event = record.value();
        reservationService.reserveItems(event);
        ack.acknowledge();
    }
}
```

### Why Kafka Excels in Specific Workloads

- **High-Throughput Event Streams**: Sequential disk I/O, OS page-cache zero-copy (`sendfile`), and producer batching/compression scale smoothly to millions of events per second.
- **Multiple Independent Consumers**: Publish `ORDER_CREATED` once; Billing, Inventory, Fraud ML, Search Indexing, and Data Warehouse each consume at their own speed.
- **Real-Time Analytics & Data Pipelines (CDC / Debezium)**: Streaming database changelogs into Kafka Streams, Flink, or ClickHouse.
- **Auditability & Replay**: Rebuilding corrupted read projections or bootstrapping brand-new services from stored event history.

---

## Chapter 7: RabbitMQ vs Apache Kafka

Neither RabbitMQ nor Kafka is universally superior—treating them as interchangeable leads to brittle systems (like forcing Kafka to behave like a per-message priority job queue, or forcing RabbitMQ to store 30 days of replayable analytics logs).

| Dimension | RabbitMQ | Apache Kafka |
| :--- | :--- | :--- |
| **Messaging Model** | Smart broker pushing messages to competing workers | Dumb broker / smart consumer pulling from an append-only log |
| **Message Storage** | In-memory queues with disk persistence/paging; **deleted upon ACK** | Sequential immutable log segments on disk regardless of reads |
| **Retention** | Transient (until ACKed, TTL expires, or queue overflows) | Time-based (`7d`), size-based, or key-compacted retention |
| **Consumer Behavior** | Competing consumers share one queue; per-message delivery tracking | Consumer groups own partitions; independent offset tracking per group |
| **Ordering** | Per-queue FIFO (broken when multiple competing consumers or requeues exist) | Strict FIFO per **partition** (maintained across retries if consumer pauses or routes to retry topic) |
| **Throughput** | Optimized for low-latency routing and moderate-to-high task queues | Optimized for massive sequential throughput via batching & zero-copy |
| **Routing Capabilities** | Rich built-in routing (Direct, Topic wildcards, Fanout, Headers) | Simple topic + partition key routing (filtering happens in consumers/streams) |
| **Retry & Failure Handling** | Native NACK/requeue, TTL queues, and DLX/DLQ per message | Consumer must handle retries (local backoff, non-blocking retry topics, DLT) |
| **Event Replay** | Impossible once consumed and ACKed | Native — reset consumer group offset to timestamp or offset `0` |
| **Operational Complexity** | Simpler to run small-to-medium setups; quorum queues for HA | Higher baseline ops: partition planning, rebalance tuning, consumer lag monitoring |

### Practical Recommendations

- **Choose RabbitMQ when** you need task distribution across worker pools, complex routing rules, priority queues, per-message TTL/delays, or request-reply job orchestration where messages are disposable after completion.
- **Choose Apache Kafka when** you need high-volume event broadcasting to multiple independent services, strict entity-level ordering, event replay, stream processing, or CDC data pipelines.
- **Hybrid Pattern**: Many mature Java platforms use **Kafka** as the central event backbone (`orders.events`, `payments.events`) and **RabbitMQ** inside the Notification domain for fine-grained email/SMS retry backoff and priority queues.

---

## Chapter 8: Other Communication Methods

Beyond REST, gRPC, RabbitMQ, and Kafka, senior backend engineers regularly integrate four additional mechanisms—each with clear sweet spots and sharp edges.

### 1. WebSocket

- **How it works**: Starts as an HTTP `Upgrade: websocket` handshake and transitions into a persistent, full-duplex TCP connection where client and server push frames anytime.
- **Use cases**: Live chat, collaborative whiteboards, multiplayer state, bidirectional trading terminals.
- **Limitations**: Stateful connections complicate horizontal scaling (requires sticky sessions or a Redis/RabbitMQ STOMP pub-sub backplane across pods); harder to cache or load balance behind standard L7 REST proxies.

### 2. Server-Sent Events (SSE)

- **How it works**: Standard HTTP response (`Content-Type: text/event-stream`) kept open so the server pushes UTF-8 text events unilaterally to the client, with automatic browser `EventSource` reconnection and `Last-Event-ID` resume support.
- **Spring Boot example (`SseEmitter` / WebFlux `Flux<ServerSentEvent>`)**:

```java
@GetMapping(value = "/api/v1/orders/{orderId}/stream", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
public Flux<ServerSentEvent<OrderStatusUpdate>> streamOrderStatus(@PathVariable UUID orderId) {
    return orderStatusStream.subscribe(orderId)
            .map(update -> ServerSentEvent.builder(update)
                    .id(update.eventId().toString())
                    .event("order-status")
                    .build());
}
```

- **Use cases**: Order tracking timelines, LLM token streaming, live operational dashboards.
- **Limitations**: Unidirectional (server-to-client only); HTTP/1.1 limits concurrent browser connections per origin (6 tabs), mitigated under HTTP/2.

### 3. Webhooks (HTTP Callbacks)

- **How it works**: Instead of polling Stripe or GitHub, you register an HTTPS callback URL. When an event happens, the third party sends a `POST` request to your endpoint.
- **Production requirements**:
  - Verify cryptographic **HMAC-SHA256 signatures** (`Stripe-Signature`) using constant-time comparison before trusting the payload.
  - Validate timestamp tolerances to block replay attacks.
  - Enqueue the raw verified payload into RabbitMQ/Kafka and return `200 OK` fast—slow webhook handlers trigger sender retries and duplicate deliveries.

### 4. SFTP / Batch File Transfer

- **How it works**: Scheduled exchange of CSV, XML (ISO 20022), or JSON batch files over SSH File Transfer Protocol.
- **Use cases**: End-of-day bank settlements, clearinghouse reconciliation, ERP/legacy partner feeds.
- **Limitations**: High latency (minutes to 24 hours), schema parsing fragility, partial-file read hazards (write `.tmp` then atomic `rename`), and duplicate batch ingestion risks without file checksum tracking.

### 5. Shared Database (The Distributed Monolith Trap)

- **What it is**: Two or more services reading and writing directly to the same SQL tables.
- **Why it is an anti-pattern**:
  - **Schema coupling**: Changing one column in `orders` breaks Deployment B unexpectedly.
  - **Hidden invariant leaks**: Bypassing Order Service APIs lets another app mutate status without running domain validation or emitting domain events.
  - **Lock & pool contention**: Heavy analytical queries from Service B exhaust connection pools and acquire row locks impacting Service A''s checkout SLA.
- **Exception**: Only acceptable temporarily as a migration seam (Strangler Fig) with strict read-only database views and a clear sunset plan.

---

## Frequently Asked Questions (Part 2)

**Why does RabbitMQ use Exchanges instead of publishing directly to Queues?**  
Indirection decouples producers from topology changes. Order Service only knows about `orders.topic.exchange`; later you can bind a Fraud queue or Audit queue to that exchange without modifying a single line of Order Service code.

**If I need strict ordering across 10,000 orders/sec in Kafka, how many partitions should I create?**  
Kafka orders strictly *per partition*, not globally across partitions. Partitioning by `orderId` or `customerId` guarantees all events for the same order arrive in order while letting dozens of partitions scale horizontally across consumer instances.

**When is SSE better than WebSocket?**  
Whenever updates only flow from server to client (live dashboards, AI response streaming, order status updates). SSE runs over plain HTTP, works seamlessly through corporate proxies/CDNs, and handles auto-reconnect natively.

---

## Part 2 Key Decisions & Next Step

- Use **RabbitMQ** for routed task queues, worker load-leveling, delays, and disposable jobs; use **Apache Kafka** for durable, replayable, multi-consumer event streams and high-throughput pipelines.
- Use **SSE** for server-push feeds, **WebSockets** for bidirectional real-time interaction, **Webhooks** for external partner callbacks, **SFTP** for legacy financial batches, and avoid **Shared Databases** across service boundaries.
- **Next in Part 3:** How to make communication genuinely reliable in the presence of crashes, duplicates, and network partitions — [Reliability, Idempotency, Outbox, Saga, CQRS & Event Sourcing](/posts/application-communication-part-3-reliability-outbox-saga-cqrs).
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('application-communication-part-3-reliability-outbox-saga-cqrs', 'Application-to-Application Communication (Part 3): Reliability, Outbox, Saga & CQRS', 'Engineering reliable distributed communication in Java: delivery guarantees vs idempotent processing, retries with jitter, circuit breakers, Transactional Outbox, Saga orchestration, CQRS, and Event Sourcing.', 'system-design', '["distributed-systems","idempotency","outbox-pattern","saga-pattern","cqrs","event-sourcing","resilience4j","java"]', NULL, 'published', '2026-12-04T11:00:00.000Z', '2026-12-04T11:00:00.000Z', 10, '["Diagram","Math","Code"]', 1, 'Application-to-Application Communication', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **Series: Application-to-Application Communication in Distributed Systems**
> - **Part 1:** [Sync vs Async, REST APIs & gRPC](/posts/application-communication-part-1-rest-grpc-sync-async)
> - **Part 2:** [RabbitMQ, Apache Kafka & Alternative Channels](/posts/application-communication-part-2-rabbitmq-kafka-messaging)
> - **Part 3 (Current):** [Reliability, Idempotency, Outbox, Saga, CQRS & Event Sourcing](/posts/application-communication-part-3-reliability-outbox-saga-cqrs)
> - **Part 4:** [Real-World E-Commerce Architecture, Decision Matrix & 20 Senior Interview Q&As](/posts/application-communication-part-4-ecommerce-architecture-interviews)

**Suggested URL slug:** `/posts/application-communication-part-3-reliability-outbox-saga-cqrs`  
**Meta description:** Learn how to prevent lost events, duplicate charges, and cascading failures in Java microservices using idempotency, Resilience4j circuit breakers, the Transactional Outbox pattern, Saga, CQRS, and Event Sourcing.

---

Adding Kafka or RabbitMQ to a microservice architecture does not automatically make it reliable. Networks drop packets right after a database commit, consumers crash between charging a credit card and acknowledging an offset, and downstream payment gateways stall under load.

In **Part 3**, we examine the reliability primitives and architectural patterns every Senior Java Backend Engineer relies on to build safe distributed workflows.

---

## Chapter 9: Communication Reliability in Distributed Systems

### Delivery Semantics vs Business-Level Processing Guarantees

Distributed messaging systems offer three delivery models, and confusing **broker delivery** with **business-level execution** causes subtle financial bugs:

1. **At-Most-Once Delivery**: Fire-and-forget (`acks=0` or auto-ack before processing). If a packet drops or a pod restarts mid-handler, the event is permanently lost. Acceptable for non-critical clickstream metrics, **never** for payments or orders.
2. **At-Least-Once Delivery**: The standard baseline (`acks=all`, manual ACK/offset commit *after* processing). If a consumer processes an order, updates its database, and crashes **10 milliseconds before sending the ACK**, the broker redelivers the same message to another instance—causing **duplicate delivery**.
3. **Exactly-Once Delivery vs Effectively-Once Processing**:
   - **Broker-level Exactly-Once Semantics (EOS)** (like Kafka''s idempotent producer + transactional read-process-write `KafkaStreams`) only governs writes inside Kafka itself—it **cannot** span an external PostgreSQL write and an HTTP call to Stripe.
   - Therefore, true end-to-end safety in microservices comes from **At-Least-Once Delivery + Idempotent Consumers**, yielding **effectively-once business processing**.

### Idempotency & Duplicate Message Handling

An operation is **idempotent** if executing it $N$ times produces the exact same business state as executing it once ($f(f(x)) = f(x)$).

#### Protecting Synchronous REST APIs (`Idempotency-Key`)

For `POST /api/v1/payments/charge`, clients pass a UUID `Idempotency-Key` header. Store `(idempotency_key, request_hash, response_status, response_body)` in PostgreSQL or Redis so client retries after a 504 gateway timeout return the original result instead of charging a card twice.

#### Protecting Asynchronous Consumers (`processed_events` Table)

The cleanest way to make a Spring Boot Kafka/RabbitMQ consumer idempotent is recording `event_id` in a `processed_events` table **inside the exact same local ACID database transaction** as the domain mutation:

```sql
CREATE TABLE processed_events (
    event_id     UUID PRIMARY KEY,
    consumer_grp VARCHAR(100) NOT NULL,
    processed_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE wallet_ledger (
    entry_id     UUID PRIMARY KEY,
    account_id   UUID NOT NULL,
    amount_cents BIGINT NOT NULL,
    reference_id UUID NOT NULL UNIQUE
);
```

```java
@Service
public class IdempotentPaymentHandler {

    private final ProcessedEventRepository processedEventRepo;
    private final PaymentGatewayClient paymentGateway;
    private final PaymentRepository paymentRepository;

    public IdempotentPaymentHandler(
            ProcessedEventRepository processedEventRepo,
            PaymentGatewayClient paymentGateway,
            PaymentRepository paymentRepository) {
        this.processedEventRepo = processedEventRepo;
        this.paymentGateway = paymentGateway;
        this.paymentRepository = paymentRepository;
    }

    @Transactional
    public void handleOrderCreated(OrderCreatedEvent event) {
        int inserted = processedEventRepo.insertIgnore(event.eventId(), "payment-service");
        if (inserted == 0) {
            // Duplicate redelivery detected atomically via PRIMARY KEY conflict -> safe no-op
            return;
        }

        // Business mutation + external idempotency key forwarded to PSP
        PaymentRecord payment = paymentRepository.createPending(event.orderId(), event.amountCents());
        paymentGateway.authorize(payment.id(), event.orderId().toString(), event.amountCents());
    }
}
```

If two duplicate events race concurrently, PostgreSQL''s primary key lock blocks the second transaction until the first commits (`inserted == 0` -> skip) or rolls back (allowing the second to retry safely).

### Retry Strategies, Exponential Backoff & Jitter

Not every failure should be retried:
- **Do NOT retry** `400 Bad Request`, JSON deserialization bugs, or `InsufficientFundsException` -> send directly to a **Dead-Letter Queue (DLQ)** to stop infinite poison-pill loops.
- **DO retry** transient socket timeouts, `503 Service Unavailable`, or PostgreSQL deadlock serialization errors—using **exponential backoff with randomized jitter** so thousands of retrying pods do not synchronize into a thundering herd:

$$
\text{delay} = \text{Uniform}\!\left(0,\ \min\left(\text{cap},\ \text{base} \cdot 2^{\text{attempt}}\right)\right)
$$

### Timeouts, Circuit Breaker & Bulkhead Patterns

Without strict failure boundaries, one degraded dependency takes down the entire fleet:

```mermaid
stateDiagram-v2
    [*] --> Closed
    Closed --> Open : "Failure rate > 50% (sliding window)"
    Open --> HalfOpen : "Wait duration elapsed (e.g. 30s)"
    HalfOpen --> Closed : "Permitted test calls succeed"
    HalfOpen --> Open : "Test calls still failing"
```

1. **Timeout Management**: Every network client must enforce connect timeout, socket read timeout, and propagated request deadlines (covered in [Part 1](/posts/application-communication-part-1-rest-grpc-sync-async)).
2. **Circuit Breaker**: Fails fast (`CallNotPermittedException`) once downstream errors breach a threshold, protecting the struggling service and freeing caller threads immediately.
3. **Bulkhead Pattern**: Isolates thread pools or semaphore permits per dependency so slow calls to Fraud Service cannot starve checkout traffic to Inventory Service (see [Chapter 3 of Java Backend Handbook](/books/java-backend-handbook/03-concurrency-and-virtual-threads)).

#### Spring Boot + Resilience4j Configuration

```yaml
resilience4j:
  circuitbreaker:
    instances:
      paymentGateway:
        slidingWindowType: COUNT_BASED
        slidingWindowSize: 20
        failureRateThreshold: 50
        waitDurationInOpenState: 20s
        permittedNumberOfCallsInHalfOpenState: 5
  bulkhead:
    instances:
      paymentGateway:
        maxConcurrentCalls: 30
        maxWaitDuration: 50ms
  retry:
    instances:
      paymentGateway:
        maxAttempts: 3
        waitDuration: 200ms
        enableExponentialBackoff: true
        exponentialBackoffMultiplier: 2
        retryExceptions:
          - java.io.IOException
          - java.util.concurrent.TimeoutException
```

```java
@Service
public class ResilientPaymentClient {

    @CircuitBreaker(name = "paymentGateway", fallbackMethod = "fallbackPending")
    @Bulkhead(name = "paymentGateway")
    @Retry(name = "paymentGateway")
    public AuthorizationResult authorize(UUID orderId, long amountCents) {
        return restClient.post()
                .uri("/psp/authorize")
                .body(new AuthRequest(orderId, amountCents))
                .retrieve()
                .body(AuthorizationResult.class);
    }

    private AuthorizationResult fallbackPending(UUID orderId, long amountCents, Throwable ex) {
        return AuthorizationResult.queuedForAsyncRetry(orderId, ex.getMessage());
    }
}
```

### Message Ordering & Eventual Consistency Hazards

When using retry topics in Kafka (`orders.events` -> `orders.events.retry-5s`), retrying a failed `ORDER_UPDATED` event out-of-band while a later `ORDER_CANCELLED` event keeps moving on the main partition can **invert state**. Protect against stale out-of-order events by including a monotonic `version` / `sequenceNumber` on entity events and rejecting updates where `incoming.version <= current.version`.

---

## Chapter 10: Important Distributed Systems Patterns

### 1. The Transactional Outbox Pattern (Solving Dual-Write)

Consider the classic **dual-write bug**:

```java
orderRepository.save(order);          // 1. PostgreSQL COMMIT succeeds
kafkaTemplate.send("orders", event);  // 2. Pod OOMs or Kafka times out -> LOST EVENT!
```

Even if you publish *inside* `@Transactional` before the DB commit, Kafka might succeed while PostgreSQL rolls back on a constraint violation—creating **phantom events** for orders that do not exist! You cannot wrap PostgreSQL and Kafka inside one fast ACID transaction without slow 2PC/XA locking.

The **Transactional Outbox Pattern** solves this cleanly: persist both the business entity and an `outbox_events` row inside the **exact same local PostgreSQL transaction**, then stream the outbox row to Kafka/RabbitMQ asynchronously.

```mermaid
flowchart LR
    Svc["Order Service (@Transactional)"] -->|"Single ACID Commit"| DB[("PostgreSQL: orders + outbox_events")]
    DB -->|"Option A: Poll (SKIP LOCKED)"| Relay["Outbox Relay Worker"]
    DB -->|"Option B: Tail WAL (CDC)"| Debezium["Debezium Kafka Connect"]
    Relay -->|Publish| Broker["Kafka / RabbitMQ"]
    Debezium -->|Stream| Broker
```

#### PostgreSQL Outbox Table & Spring Boot Atomic Save

```sql
CREATE TABLE outbox_events (
    id             UUID PRIMARY KEY,
    aggregate_type VARCHAR(64)  NOT NULL,
    aggregate_id   VARCHAR(64)  NOT NULL,
    event_type     VARCHAR(64)  NOT NULL,
    payload        JSONB        NOT NULL,
    created_at     TIMESTAMPTZ  NOT NULL DEFAULT now(),
    published_at   TIMESTAMPTZ
);

CREATE INDEX idx_outbox_unpublished
    ON outbox_events (created_at)
    WHERE published_at IS NULL;
```

```java
@Service
public class OrderCommandService {

    private final OrderRepository orderRepository;
    private final OutboxEventRepository outboxRepository;
    private final ObjectMapper objectMapper;

    public OrderCommandService(
            OrderRepository orderRepository,
            OutboxEventRepository outboxRepository,
            ObjectMapper objectMapper) {
        this.orderRepository = orderRepository;
        this.outboxRepository = outboxRepository;
        this.objectMapper = objectMapper;
    }

    @Transactional
    public Order placeOrder(CreateOrderCommand cmd) throws JsonProcessingException {
        Order order = orderRepository.save(Order.pending(cmd.customerId(), cmd.totalCents()));

        OrderCreatedEvent payload = new OrderCreatedEvent(
                UUID.randomUUID(),
                order.getId(),
                order.getCustomerId(),
                order.getTotalCents(),
                Instant.now());

        outboxRepository.save(new OutboxEvent(
                payload.eventId(),
                "Order",
                order.getId().toString(),
                "ORDER_CREATED",
                objectMapper.writeValueAsString(payload)));

        return order;
    }
}
```

#### Polling Publisher vs Change Data Capture (CDC)

- **Polling Publisher**: A scheduled worker queries `SELECT * FROM outbox_events WHERE published_at IS NULL ORDER BY created_at LIMIT 100 FOR UPDATE SKIP LOCKED`, publishes to Kafka, and stamps `published_at`. Simple to deploy with zero extra infra; slightly higher DB polling load and latency (~100–500ms).
- **CDC (Debezium)**: Tails PostgreSQL''s Write-Ahead Log (WAL) directly and streams new `outbox_events` inserts to Kafka with sub-second latency and zero polling queries on the DB—at the cost of running Kafka Connect + Debezium.
- Because both mechanisms guarantee **at-least-once** emission, downstream consumers **still require idempotency**.

### 2. The Saga Pattern (Distributed Transactions)

In microservices, each service owns its own database. Classic Two-Phase Commit (`2PC` / XA) holds locks across remote services, destroys throughput, and blocks when a coordinator fails.

A **Saga** models a multi-service business process as a sequence of local ACID transactions. If step $k$ fails, the Saga executes **compensating transactions** ($C_{k-1}, \dots, C_1$) to semantically undo prior committed steps.

#### Choreography vs Orchestration

- **Choreography**: Services react to domain events directly (`ORDER_CREATED` -> Payment -> `PAYMENT_FAILED` -> Inventory releases -> Order cancels). Minimal central coordinator, great for 2–4 steps, but flow becomes hard to trace when 8+ services react to each other.
- **Orchestration**: A dedicated coordinator (e.g., an `OrderSagaOrchestrator` state machine or Temporal/Camunda) explicitly commands each step (`ReserveInventory` -> `AuthorizePayment`) and invokes compensations (`ReleaseInventory`, `CancelOrder`) on failure. Explicit visibility and easy timeout handling, at the cost of maintaining the orchestrator service.

```mermaid
sequenceDiagram
    autonumber
    participant O as "Order Service (Saga)"
    participant I as "Inventory Service"
    participant P as "Payment Service"

    O->>I: "Reserve Stock (SKU-42, qty=2)"
    I-->>O: "StockReserved"
    O->>P: "Charge Card ($120)"
    P-->>O: "PaymentDeclined (Insufficient Funds)"
    Note over O,I: "Compensating Transaction Rollback"
    O->>I: "Release Stock Reservation (SKU-42, qty=2)"
    I-->>O: "StockReleased"
    O->>O: "Transition Order -> CANCELLED"
```

> [!IMPORTANT]
> Compensating actions must themselves be **idempotent and retryable** (a "semantic undo" like `RefundPayment` or `ReleaseReservation`, since you cannot literally rewind time after an email or external PSP call).

### 3. CQRS (Command Query Responsibility Segregation)

**CQRS** separates the **Write (Command) Model**—normalized tables enforcing strict invariants—from the **Read (Query) Model**—denormalized projections tailored for fast UI queries (Elasticsearch, Redis, or read-optimized Postgres views).

- **When it helps**: Order Service stores normalized orders + line items in PostgreSQL, publishes `ORDER_CREATED` / `PAYMENT_CAPTURED` / `SHIPMENT_DISPATCHED` events to Kafka, and a separate Search/Dashboard projection writes a single flat JSON document per order for instant customer-support filtering.
- **Trade-off**: Read models are **eventually consistent**; do not adopt CQRS everywhere for simple CRUD services where a standard SQL read replica suffices.

### 4. Event Sourcing

Instead of overwriting a row''s current state (`UPDATE orders SET status = ''SHIPPED''`), **Event Sourcing** persists every state transition as an immutable sequence of domain events inside an **Event Store** (`OrderPlaced`, `PaymentCaptured`, `OrderShipped`). Current entity state is derived by replaying (folding) its event stream, optionally accelerated with periodic **snapshots**.

- **Advantages**: Complete audit history, time-travel debugging, ability to derive new projections retroactively from day one.
- **Trade-offs**: Steep learning curve, schema upcasting complexity when old events evolve over years, and awkward querying without pairing with CQRS read projections. For most enterprise Java microservices, **relational state + Transactional Outbox** delivers 90% of event-driven benefits with far lower complexity.

---

## Frequently Asked Questions (Part 3)

**Why can''t we just wrap a Kafka `send()` inside Spring `@Transactional` and skip the Outbox table?**  
Because `KafkaTransactionManager` only rolls back Kafka''s internal transaction coordinator—it is **not** a distributed 2PC coordinator across PostgreSQL and Kafka. If the JVM crashes right after PostgreSQL commits and before `KafkaTransactionManager` commits (or vice versa), state diverges silently.

**What is the difference between a retry and a Circuit Breaker?**  
A **retry** attempts to overcome a momentary glitch on a single request; a **Circuit Breaker** stops calling an already-broken downstream service altogether across *all* incoming requests for a cooldown window so latency doesn''t pile up.

**Does Event Sourcing require Kafka?**  
No. Kafka is often used for *inter-service event streaming*, whereas an Event Store (EventStoreDB, Marten, or an indexed `domain_events` table in PostgreSQL with optimistic concurrency `UNIQUE(aggregate_id, version)`) handles per-aggregate optimistic locking cleanly.

---

## Part 3 Key Decisions & Next Step

- Guarantee business safety via **At-Least-Once Delivery + Idempotent Consumers** (`processed_events` table inside the local DB transaction).
- Never dual-write across a database and message broker: use the **Transactional Outbox Pattern**.
- Coordinate cross-service workflows with **Sagas + Compensating Transactions**, and protect synchronous boundaries with **Timeouts, Bulkheads, and Circuit Breakers**.
- **Next in Part 4:** Putting everything together into a complete **Spring Boot E-Commerce Reference Architecture**, full **Technology Decision Matrix**, and **20 Senior Backend Interview Questions & Answers** in [Part 4](/posts/application-communication-part-4-ecommerce-architecture-interviews).
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('application-communication-part-4-ecommerce-architecture-interviews', 'Application-to-Application Communication (Part 4): E-Commerce Architecture & 20 Interview Q&As', 'End-to-end Spring Boot e-commerce communication blueprint (API Gateway, Kafka, Redis, Postgres Outbox), failure playbooks, technology decision matrix, and 20 Senior Java interview Q&As.', 'system-design', '["system-design","ecommerce-architecture","spring-boot","kafka","microservices","interview-questions","java"]', NULL, 'published', '2026-12-04T12:00:00.000Z', '2026-12-04T12:00:00.000Z', 12, '["Diagram","Code"]', 1, 'Application-to-Application Communication', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **Series: Application-to-Application Communication in Distributed Systems**
> - **Part 1:** [Sync vs Async, REST APIs & gRPC](/posts/application-communication-part-1-rest-grpc-sync-async)
> - **Part 2:** [RabbitMQ, Apache Kafka & Alternative Channels](/posts/application-communication-part-2-rabbitmq-kafka-messaging)
> - **Part 3:** [Reliability, Idempotency, Outbox, Saga, CQRS & Event Sourcing](/posts/application-communication-part-3-reliability-outbox-saga-cqrs)
> - **Part 4 (Current):** [Real-World E-Commerce Architecture, Decision Matrix & 20 Senior Interview Q&As](/posts/application-communication-part-4-ecommerce-architecture-interviews)

**Suggested URL slug:** `/posts/application-communication-part-4-ecommerce-architecture-interviews`  
**Meta description:** Complete Java Spring Boot microservices architecture example combining REST, Kafka, PostgreSQL Outbox, and Redis. Includes failure-handling playbooks, a protocol selection matrix, and 20 Senior Backend interview questions.

---

Across Parts 1–3, we covered synchronous protocols ([REST & gRPC](/posts/application-communication-part-1-rest-grpc-sync-async)), asynchronous brokers ([RabbitMQ & Kafka](/posts/application-communication-part-2-rabbitmq-kafka-messaging)), and reliability foundations ([Idempotency, Outbox & Saga](/posts/application-communication-part-3-reliability-outbox-saga-cqrs)).

In **Part 4**, we synthesize all of those choices into a concrete **Spring Boot E-Commerce Architecture**, walk through 6 real production failure scenarios, present a practical **Decision-Making Matrix**, and close with **20 Senior Backend Developer Interview Questions & Answers**.

---

## Chapter 11: Real-World E-Commerce Architecture in Java Spring Boot

### System Topology

Each business service owns its own PostgreSQL schema, uses Redis for fast idempotency/status caching and rate limiting (see [Designing a Distributed Rate Limiter](/posts/designing-distributed-rate-limiter)), and communicates asynchronously over **Apache Kafka** via the Transactional Outbox pattern.

```mermaid
flowchart TB
    Client["Web / Mobile Client"] -->|HTTPS REST + SSE| GW["API Gateway (Rate Limit + JWT)"]
    GW -->|"Sync REST"| OrderSvc["Order Service (Spring Boot)"]
    GW -->|"Sync gRPC / REST"| InvRead["Inventory Query Cache"]

    OrderSvc -->|ACID TX| OrderDB[("PostgreSQL: orders + outbox")]
    OrderSvc -.->|Idempotency Cache| Redis[("Redis Cluster")]
    OrderDB -->|Debezium / Poller| Kafka[["Apache Kafka Event Bus"]]

    Kafka -->|"orders.events"| PaySvc["Payment Service"]
    Kafka -->|"payments.events"| InvSvc["Inventory Service"]
    Kafka -->|"payments.events"| OrderSvc
    Kafka -->|"orders / payments"| NotifSvc["Notification Service"]

    PaySvc -->|ACID TX| PayDB[("PostgreSQL: payments + processed_events")]
    PaySvc -->|HTTPS + Resilience4j| PSP["External Payment Gateway"]
    InvSvc -->|ACID TX| InvDB[("PostgreSQL: inventory + processed_events")]
    NotifSvc -->|SMTP / Push API| Providers["Email / SMS Providers"]
```

### Complete Order Lifecycle Sequence

1. **Client submits checkout** (`POST /api/v1/orders`) with `Idempotency-Key`.
2. **Order Service** checks Redis/DB for the idempotency key, saves `Order(status=PENDING)` + `outbox_events(ORDER_CREATED)` in **one PostgreSQL transaction**, and immediately returns `202 Accepted` (`{ orderId, status: "PENDING" }`).
3. **Outbox Relay / Debezium** publishes `ORDER_CREATED` to Kafka topic `orders.events` keyed by `orderId`.
4. **Payment Service** consumes `ORDER_CREATED`, checks `processed_events`, authorizes the charge with the external PSP (protected by Resilience4j timeout, retry, and circuit breaker), and persists `Payment` + `outbox_events(PAYMENT_SUCCESS | PAYMENT_FAILED)`.
5. **Inventory Service** consumes `PAYMENT_SUCCESS`, reserves stock (`UPDATE inventory SET available = available - qty WHERE sku = ? AND available >= qty`), and emits `INVENTORY_RESERVED` (or `INVENTORY_DEPLETED` to trigger a Saga refund).
6. **Order Service** consumes `INVENTORY_RESERVED` or `PAYMENT_FAILED` and updates the final order state (`CONFIRMED` or `CANCELLED`), pushing live status updates to the client over **SSE** (`/api/v1/orders/{id}/stream`).
7. **Notification Service** consumes terminal events (`CONFIRMED`, `CANCELLED`) independently and sends confirmation emails or failure alerts.

```mermaid
sequenceDiagram
    autonumber
    participant C as "Customer"
    participant GW as "API Gateway"
    participant O as "Order Service"
    participant K as "Apache Kafka"
    participant P as "Payment Service"
    participant I as "Inventory Service"
    participant N as "Notification Service"

    C->>GW: "POST /api/v1/orders (Idempotency-Key)"
    GW->>O: "Forward Authenticated Request"
    O->>O: "TX: Save Order PENDING + Outbox ORDER_CREATED"
    O-->>C: "202 Accepted (PENDING)"
    O->>K: "Publish ORDER_CREATED"

    K-->>P: "Deliver ORDER_CREATED"
    P->>P: "TX: Idempotency Check + Charge PSP + Outbox PAYMENT_SUCCESS"
    P->>K: "Publish PAYMENT_SUCCESS"

    K-->>I: "Deliver PAYMENT_SUCCESS"
    I->>I: "TX: Deduct Stock + Outbox INVENTORY_RESERVED"
    I->>K: "Publish INVENTORY_RESERVED"

    K-->>O: "Deliver INVENTORY_RESERVED"
    O->>O: "Update Order -> CONFIRMED"
    K-->>N: "Deliver ORDER_CONFIRMED"
    N->>C: "Send Receipt Email / Push"
```

### Standardized Event Payloads

Every Kafka event carries envelope metadata (`eventId`, `correlationId`, `causationId`, `schemaVersion`, `occurredAt`) for distributed tracing and idempotency:

```json
{
  "eventId": "f47ac10b-58cc-4372-a567-0e02b2c3d479",
  "eventType": "ORDER_CREATED",
  "schemaVersion": 1,
  "correlationId": "trace-9c2d1f8a",
  "causationId": "req-001928",
  "occurredAt": "2026-12-04T12:00:00.120Z",
  "payload": {
    "orderId": "8f14e45f-ea71-4090-9b93-22a1c3f11200",
    "customerId": "cust-48219",
    "currency": "USD",
    "totalAmountCents": 14900,
    "items": [
      { "sku": "MECH-KB-01", "quantity": 1, "unitPriceCents": 14900 }
    ]
  }
}
```

```json
{
  "eventId": "2d931510-d99f-494a-8c67-87feb05e1594",
  "eventType": "PAYMENT_FAILED",
  "schemaVersion": 1,
  "correlationId": "trace-9c2d1f8a",
  "causationId": "f47ac10b-58cc-4372-a567-0e02b2c3d479",
  "occurredAt": "2026-12-04T12:00:01.450Z",
  "payload": {
    "orderId": "8f14e45f-ea71-4090-9b93-22a1c3f11200",
    "reasonCode": "CARD_DECLINED",
    "retryable": false
  }
}
```

### Spring Boot Service Implementation Sketch

```java
@RestController
@RequestMapping("/api/v1/orders")
public class OrderCheckoutController {

    private final OrderCheckoutService checkoutService;

    public OrderCheckoutController(OrderCheckoutService checkoutService) {
        this.checkoutService = checkoutService;
    }

    @PostMapping
    public ResponseEntity<OrderAcceptedResponse> checkout(
            @Valid @RequestBody CheckoutRequest request,
            @RequestHeader("Idempotency-Key") String idempotencyKey) {
        OrderAcceptedResponse response = checkoutService.submitOrder(request, idempotencyKey);
        return ResponseEntity.accepted().body(response);
    }
}

@Service
public class OrderCheckoutService {

    private final StringRedisTemplate redis;
    private final OrderRepository orderRepo;
    private final OutboxRepository outboxRepo;
    private final ObjectMapper mapper;

    public OrderCheckoutService(
            StringRedisTemplate redis,
            OrderRepository orderRepo,
            OutboxRepository outboxRepo,
            ObjectMapper mapper) {
        this.redis = redis;
        this.orderRepo = orderRepo;
        this.outboxRepo = outboxRepo;
        this.mapper = mapper;
    }

    @Transactional
    public OrderAcceptedResponse submitOrder(CheckoutRequest req, String idempotencyKey) {
        String cacheKey = "order:idem:" + idempotencyKey;
        String existingOrderId = redis.opsForValue().get(cacheKey);
        if (existingOrderId != null) {
            return new OrderAcceptedResponse(UUID.fromString(existingOrderId), "PENDING");
        }

        // Enforce DB uniqueness on idempotencyKey too in case Redis key expired or evicted
        Order order = orderRepo.findByIdempotencyKey(idempotencyKey)
                .orElseGet(() -> persistOrderAndOutbox(req, idempotencyKey));

        redis.opsForValue().setIfAbsent(cacheKey, order.getId().toString(), Duration.ofHours(24));
        return new OrderAcceptedResponse(order.getId(), order.getStatus().name());
    }

    private Order persistOrderAndOutbox(CheckoutRequest req, String idempotencyKey) {
        Order saved = orderRepo.save(Order.createPending(req.customerId(), req.items(), idempotencyKey));
        outboxRepo.save(OutboxRecord.forOrderCreated(saved, mapper));
        return saved;
    }
}
```

### Failure-Scenario Playbook

1. **Payment Timeout**: Payment Service enforces a strict 3-second HTTP timeout to the external PSP and forwards `orderId` as the PSP idempotency key. On timeout, Payment Service either retries once with backoff or queries PSP status (`GET /charges?idempotency_key=...`) before concluding failure, avoiding blind double-charges.
2. **Duplicate Events**: Every Kafka consumer runs an atomic `INSERT INTO processed_events ... ON CONFLICT DO NOTHING` inside its `@Transactional` business block. Duplicate deliveries are acknowledged and discarded safely.
3. **Consumer Failure (Pod Crash Mid-Processing)**: Because `enable-auto-commit: false` and manual acknowledgment run *after* the database commit, a crashing pod never advances the consumer group offset. Kafka rebalances that partition to a healthy pod, which reprocesses cleanly using idempotency.
4. **Broker Unavailable**: Order Service still commits customer orders + `outbox_events` rows into PostgreSQL without losing checkout availability. Once Kafka recovers, the Outbox Relay/Debezium catches up automatically and drains the backlog.
5. **Database Transaction Failure**: If `OrderRepository.save()` or `OutboxRepository.save()` fails, the entire `@Transactional` block rolls back—no partial order is stored and no phantom `ORDER_CREATED` event is emitted. Client receives `5xx` and safely retries with the same `Idempotency-Key`.
6. **Service Unavailable (e.g., Inventory or Notification Down)**: Kafka buffers events on disk across retention windows (e.g., 7 days). Order checkout remains unaffected (`202 Accepted`), and downed services automatically catch up from their last committed offset upon restart.

---

## Chapter 12: Decision-Making Guide

No single protocol fits every workload. Choose based on **latency budget**, **coupling tolerance**, **throughput**, **consistency requirements**, **payload contracts**, and **team operational maturity**.

### Communication Technology Selection Matrix

| Requirement | Recommended Technology | Why It Fits |
| :--- | :--- | :--- |
| Retrieve customer profile or catalog page | **REST (HTTP + JSON)** | Cacheable (`ETag` / CDN), browser-native, simple debugging |
| Internal high-fanout, low-latency microservice RPC | **gRPC (HTTP/2 + Protobuf)** | Multiplexed binary framing, compact payloads, strict `.proto` contracts, deadlines |
| Background email, invoice PDF, or scheduled job | **RabbitMQ** | Worker load-leveling (`prefetch`), routing exchanges, TTL retry queues & DLQ |
| High-throughput event streaming, CDC & multi-consumer fan-out | **Apache Kafka** | Append-only partitioned log, independent consumer groups, replay, high throughput |
| Real-time bidirectional chat or live collaboration | **WebSocket** | Full-duplex persistent socket frames initiated over HTTP Upgrade |
| Server-to-client live order tracking or AI token streaming | **Server-Sent Events (SSE)** | Unidirectional push over plain HTTP with built-in browser `Last-Event-ID` reconnect |
| Third-party payment / SaaS callback (Stripe, GitHub) | **Webhook (HTTPS + HMAC)** | Event-driven external integration without continuous polling |
| End-of-day bank settlement / batch ERP reconciliation | **SFTP + Batch Files** | Standard audited exchange format (CSV/XML/ISO 20022) across legacy institutions |

---

## Chapter 13: 20 Senior Backend Developer Interview Questions & Answers

### 1. What is the difference between synchronous and asynchronous communication?
In **synchronous** communication, the caller sends a request and waits for a response before completing its logical step (coupling availability and tail latency). In **asynchronous** communication, the producer hands a message or event to a broker and proceeds immediately once the broker acknowledges persistence, decoupling execution in time.

### 2. REST vs gRPC — how do you decide between them?
REST is an HTTP architectural style best for public/browser APIs, simple CRUD, and HTTP caching using JSON. gRPC is a binary RPC framework over HTTP/2 with Protobuf schemas, ideal for low-latency internal microservice meshes, polyglot teams needing strict contracts, and native streaming.

### 3. RabbitMQ vs Kafka — why aren''t they interchangeable?
RabbitMQ is a smart **message queue** broker: it routes messages through exchanges into queues and deletes them once ACKed. Kafka is a distributed **commit log**: it appends immutable records into partitioned topics retained for days/weeks, allowing multiple independent consumer groups to read and replay offsets at their own pace.

### 4. What happens if a consumer crashes while processing a message?
If auto-commit/auto-ack is disabled (which it must be for critical workloads), the unacknowledged message or uncommitted Kafka offset is not marked complete. The broker detects the closed connection or missed consumer heartbeat/rebalance and redelivers the message to another healthy consumer instance.

### 5. How do you prevent duplicate message processing?
Combine **at-least-once** delivery with an **idempotent consumer**: persist the incoming `eventId` in a unique-keyed `processed_events` table inside the **same local ACID transaction** as your business table updates (`INSERT ... ON CONFLICT DO NOTHING`), or use domain-natural unique constraints (like `UNIQUE(order_id)` on a payment ledger).

### 6. What is idempotency?
A property of an operation where applying it multiple times produces the exact same end state and side effect as applying it once. In distributed systems, idempotency makes retries safe across REST APIs (`Idempotency-Key` headers) and async message consumers (`eventId` deduplication).

### 7. How do you guarantee reliable event publishing when updating a database?
Avoid dual writes. Use the **Transactional Outbox Pattern** (persist domain state and an outbox event row in one local ACID database transaction) and publish asynchronously via a polling relay or Debezium CDC.

### 8. What is the Outbox Pattern and what are its two publishing mechanisms?
It stores outbound domain events in an `outbox_events` SQL table inside the service''s local database transaction. Events are relayed to the broker either by a **Polling Publisher** (`SELECT ... FOR UPDATE SKIP LOCKED`) or **Change Data Capture (CDC)** (e.g., Debezium reading PostgreSQL WAL logs).

### 9. What is eventual consistency?
A consistency model where, after a write completes in one service, replicas or downstream services do not reflect the change instantaneously across the entire system, but are guaranteed to converge to a consistent state over time provided updates stop—for example, Order `PENDING` transitioning to `CONFIRMED` milliseconds after Payment & Inventory process events.

### 10. How do you handle distributed transactions across microservices without 2PC?
Use the **Saga Pattern**: decompose the multi-service workflow into local ACID transactions where each step emits events or executes under an orchestrator, paired with idempotent **compensating transactions** (semantic undos like `ReleaseInventory` or `RefundPayment`) when a downstream step fails.

### 11. How do Kafka consumer groups work?
A consumer group shares consumption across topic partitions: Kafka assigns each partition to **exactly one consumer instance** within that group for parallel scaling. Separate consumer groups (e.g., `payment-service` vs `analytics`) maintain independent offsets and each receive every message in the topic.

### 12. How does Kafka guarantee message ordering?
Kafka guarantees strict FIFO ordering **within a single partition**. To keep all events for a single entity (`orderId` or `accountId`) strictly ordered, pass that entity ID as the Kafka message key so consistent hashing routes all its events to the same partition.

### 13. What happens when a message cannot be processed (poison pill)?
Retrying malformed JSON or invalid business states indefinitely blocks partitions or burns CPU. Route non-retryable errors—and messages exceeding max retry attempts—into a **Dead-Letter Queue (DLQ)** or **Dead-Letter Topic (DLT)** with alert monitoring, allowing healthy messages to keep moving and engineers to inspect/replay fixed payloads.

### 14. How do you handle service-to-service timeouts cleanly?
Always set explicit connect timeouts, socket/read timeouts, and **propagated request deadlines** (e.g., remaining budget headers or gRPC deadlines). Bound retries exclusively to idempotent operations with exponential backoff + jitter so stalled dependencies do not exhaust upstream threads.

### 15. What is a Circuit Breaker?
A stateful resilience proxy (`CLOSED` -> `OPEN` -> `HALF_OPEN`) that monitors downstream error/slow-call rates over a sliding window. When failures cross a threshold, it trips `OPEN` and fails requests immediately without waiting for network timeouts, giving the failing service breathing room to recover.

### 16. What is the Saga Pattern, and when do you pick Choreography vs Orchestration?
Saga coordinates multi-service transactions via local commits plus compensating rollbacks. Pick **Choreography** for simple 2–4 step reactive flows with minimal coupling; pick **Orchestration** when workflows grow complex (5+ steps, branching, timeouts, explicit state visibility).

### 17. How do you avoid cascading failures across microservices?
Combine four layers: **strict timeouts & deadlines**, **Circuit Breakers** (fail fast), **Bulkheads** (isolate thread pools/semaphores per dependency so one slow downstream cannot starve others), and **load shedding / rate limiting** at edge gateways alongside async decoupling where synchronous answers aren''t strictly required.

### 18. How do you handle message retries without breaking ordering or overloading downstream systems?
Distinguish transient vs permanent errors; apply exponential backoff with randomized jitter; cap max attempts before moving to a DLQ. In RabbitMQ, use TTL delay exchanges + DLX; in Kafka, either pause the consumer briefly for short local retries or route failed keys to non-blocking retry topics while enforcing entity version checks to drop stale out-of-order updates.

### 19. When should you choose REST over messaging?
Choose REST when the caller requires immediate synchronous confirmation or data to render a UI/make an authorization decision (`GET /orders/{id}`, `POST /auth/token`, catalog search), or when exposing clean public/partner HTTP APIs.

### 20. How would you design communication between 10 microservices?
Start by separating **queries/commands needing immediate answers** (REST at the edge Gateway, REST or gRPC internally with timeouts, bulkheads, and circuit breakers) from **cross-domain workflows & notifications** (Kafka event backbone with Transactional Outbox, schema versioning, `correlationId` tracing, idempotent consumers, and DLTs). Avoid shared databases, isolate Sagas where multi-step rollbacks apply, and use RabbitMQ or dedicated worker queues for delayed background jobs like email/SMS.

---

## Series Conclusion

Reliable application-to-application communication is not about picking a single silver-bullet framework. Senior backend architecture matches **REST** for clean edge resources, **gRPC** for tight internal contracts and streams, **RabbitMQ** for routed task queues, **Apache Kafka** for durable event backbones, and **Outbox + Idempotency + Sagas + Circuit Breakers** to guarantee correctness when networks inevitably fail.

For deeper reading across this knowledge base, check out:
- [Java Backend Engineering Handbook](/books/java-backend-handbook)
- [System Design Field Guide](/books/system-design-field-guide)
- [Designing a Distributed Rate Limiter with Redis Lua & Token Buckets](/posts/designing-distributed-rate-limiter)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ash-a-leading-physical-ai-model-built-for-the-edge', 'Ash: a leading Physical AI model built for the edge', 'Curated from Hugging Face Blog', 'ai', '["radar"]', NULL, 'published', '2026-12-04T18:14:37.507Z', '2026-12-04T18:14:37.507Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://huggingface.co/blog/MultiverseComputingCAI/ash-a-compact-robot-model', 'Hugging Face Blog', 1, '> [!NOTE]
> **Source:** [Hugging Face Blog](https://huggingface.co/blog/MultiverseComputingCAI/ash-a-compact-robot-model) · **Topic:** `AI` · **Published:** Dec 4, 2026

## Overview

Automatically curated engineering article from Hugging Face Blog matching your subscribed "AI" topic.

## Key Metadata

- **Focus Area:** AI
- **Detected Tags:** `AI`
- **Origin Link:** [Read full article on Hugging Face Blog](https://huggingface.co/blog/MultiverseComputingCAI/ash-a-compact-robot-model)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('august-2026-baseline-monthly-digest', 'August 2026 Baseline monthly digest', 'Read about various happenings with Baseline during August 2026.', 'frontend', '["radar"]', NULL, 'published', '2026-12-04T09:32:23.189Z', '2026-12-04T09:32:23.189Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://web.dev/blog/baseline-digest-aug-2026?hl=en', 'web.dev Engineering', 1, '> [!NOTE]
> **Source:** [web.dev Engineering](https://web.dev/blog/baseline-digest-aug-2026?hl=en) · **Topic:** `Frontend` · **Published:** Sep 28, 2026

## Overview

Read about various happenings with Baseline during August 2026.

## Key Metadata

- **Focus Area:** Frontend
- **Detected Tags:** `Frontend`
- **Origin Link:** [Read full article on web.dev Engineering](https://web.dev/blog/baseline-digest-aug-2026?hl=en)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('autocomplete-is-fast-because-the-hard-work-happened-yesterday', 'Autocomplete Is Fast Because the Hard Work Happened Yesterday', 'Search suggestions in milliseconds come from a trie that stores its answers ahead of time. Runnable Python and the caching layers inside.', 'algorithms', '["radar","systemdesign","algorithms","interview","programming"]', NULL, 'published', '2026-12-08T09:09:27.534Z', '2026-12-08T09:09:27.534Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://dev.to/aj0070/autocomplete-is-fast-because-the-hard-work-happened-yesterday-55me', 'Dev.to · Algorithms & DS', 1, '> [!NOTE]
> **Source:** [Dev.to · Algorithms & DS](https://dev.to/aj0070/autocomplete-is-fast-because-the-hard-work-happened-yesterday-55me) · **Topic:** `Algorithms` · **Published:** Dec 8, 2026 · **Author:** Jash Ambaliya

## Overview

Search suggestions in milliseconds come from a trie that stores its answers ahead of time. Runnable Python and the caching layers inside.

## Key Metadata

- **Focus Area:** Algorithms
- **Detected Tags:** `systemdesign`, `algorithms`, `interview`, `programming`
- **Origin Link:** [Read full article on Dev.to · Algorithms & DS](https://dev.to/aj0070/autocomplete-is-fast-because-the-hard-work-happened-yesterday-55me)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('b-tree-vs-lsm-tree-database-internals', 'B-Tree vs LSM-Tree Storage Engines: Write Amplification & Read Latency', 'Comparing page-oriented B+Trees (PostgreSQL, InnoDB) against append-only Log-Structured Merge Trees (RocksDB, Cassandra) with complexity math and write-path diagrams.', 'database', '["database","storage-engine","b-tree","lsm-tree"]', NULL, 'published', '2026-11-16T08:45:00.000Z', '2026-11-18T12:00:00.000Z', 2, '["Diagram","Math","Code"]', 0, NULL, NULL, 'en', NULL, NULL, NULL, 0, 'Almost every OLTP database storage engine falls into one of two families: **in-place update B-Trees** (PostgreSQL, MySQL InnoDB) or **append-only Log-Structured Merge (LSM) Trees** (RocksDB, Pebble, Cassandra). Choosing the wrong storage model manifests directly as unpredictable tail latency or SSD wear.

## Asymptotic Read & Write Complexity

For a dataset of $N$ keys with page/block capacity $B$ and LSM size ratio $T$ across $L = \lceil \log_T(N / M) \rceil$ levels (where $M$ is memory buffer size):

$$
\text{B-Tree Point Read} = O(\log_B N), \qquad \text{LSM Point Read (without Bloom Filter)} = O\left(\log_T \frac{N}{M} \cdot \log_B N\right)
$$

With per-SSTable **Bloom filters** using $k$ bits per key, unnecessary disk seeks drop to false-positive probability $p \approx e^{-k (\ln 2)^2}$, bringing expected point reads close to $O(1)$ SSTable check.

## LSM-Tree Write & Compaction Pipeline

```mermaid
flowchart LR
    Write[Client PUT / DELETE] --> WAL[Append-Only WAL on Disk]
    Write --> MemTable[In-Memory SkipList MemTable]
    MemTable -->|Threshold Reached| Imm[Immutable MemTable]
    Imm -->|Flush Sequentially| L0[SSTable Level 0]
    L0 -->|Background Compaction| L1[SSTable Level 1]
    L1 -->|Leveled Merge Sort| L2[SSTable Level 2]
```

Because writes go sequentially to the Write-Ahead Log (WAL) and an in-memory MemTable, LSM engines convert random writes into sequential disk I/O.

## Architectural Trade-Off Matrix

| Metric | B+Tree (PostgreSQL / InnoDB) | LSM-Tree (RocksDB / Cassandra) |
| :--- | :--- | :--- |
| Write pattern | Random 4KB–16KB page overwrites + WAL | Sequential WAL + MemTable flush |
| Read predictability | High (bounded tree height, e.g. 3–4 hops) | Variable without Bloom filters / cache |
| Space amplification | Page fragmentation (~30–50% overhead) | Lower due to dense sorted SSTables |
| Background work | Page splits & vacuum / purge | Compaction (CPU + disk bandwidth spikes) |

```sql
-- Observing B-Tree index depth and buffer cache hits in PostgreSQL
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, email, created_at
FROM users
WHERE email = ''engineer@folio.dev'';
```

> [!TIP]
> If your workload is write-heavy time-series telemetry or append-only event ingestion, LSM-Trees shine. If you need consistent point-read latency, rich secondary indexes, and predictable range scans under heavy concurrency, B+Trees remain hard to beat.
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('backend-part-1-api-design-pagination-versioning', 'Backend Engineering Essentials (Part 1): API Design, Cursor Pagination & Versioning', 'Applying the Google Cloud API Design Guide: resource modeling, opaque cursor pagination, RFC 9457 ProblemDetail errors, and safe API versioning.', 'backend', '["api-design","rest","pagination","google-api-guide"]', NULL, 'published', '2026-12-03T10:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Backend Engineering Essentials', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Follow **Google''s API Design Guide**: model nouns as resource hierarchies (`/v1/customers/{id}/orders`), paginate large feeds with opaque `pageToken` cursors instead of `OFFSET`, and return structured RFC 9457 error objects.

## Resource-Oriented Design & Standard Methods

- **Resources over RPC Verbs**: Prefer `POST /v1/orders` and `POST /v1/orders/{id}:cancel` (custom method only when standard CRUD doesn''t fit cleanly) over `/createOrder` or `/doCancelOrder`.
- **Consistent Envelopes & RFC 9457 Errors**: Never return inconsistent string errors—use Spring Boot `ProblemDetail` (`type`, `title`, `status`, `detail`, `instance`, plus field errors).

```mermaid
flowchart LR
    Req["GET /v1/orders?pageSize=20&pageToken=eyJ..."] --> Decode["Decode Base64 Keyset Cursor"]
    Decode --> SQL["Keyset SQL: WHERE (created_at, id) < (?, ?) LIMIT 21"]
    SQL --> Page["Return 20 items + nextPageToken"]
```

## Cursor (`pageToken`) vs Offset Pagination

| Aspect | Offset (`?page=500&size=20`) | Cursor (`?pageToken=...&pageSize=20`) |
| :--- | :--- | :--- |
| **Deep page latency** | Degrades linearly ($O(N)$ rows scanned & skipped) | Constant index seek ($O(\log N)$) |
| **Live inserts/deletes** | Causes duplicate or skipped rows across pages | Stable keyset position |
| **Random page jump** | Easy (`Jump to Page 42`) | Next/Prev traversal only |

```json
{
  "items": [{ "orderId": "ord_91", "totalCents": 4900 }],
  "nextPageToken": "MjAyNi0xMi0wNFQxMDowMDowMFp8b3JkXzkx"
}
```

## Safe API Versioning & Evolution

- **Additive changes are backward-compatible**: Adding optional response fields or optional request fields never needs a `/v2/` bump.
- **Breaking changes** (renaming/removing fields, tightening validation) require a major version prefix (`/v2/orders`) with clear deprecation headers (`Sunset`, `Deprecation`).

## Recommended Sources

- [Google Cloud API Design Guide](https://cloud.google.com/apis/design)
- [RFC 9457 — Problem Details for HTTP APIs](https://www.rfc-editor.org/rfc/rfc9457)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('backend-part-2-auth-sessions-jwt-oauth2-owasp', 'Backend Engineering Essentials (Part 2): AuthN, Sessions vs JWT, OAuth 2.0 & OWASP Top 10', 'Choosing stateful Redis sessions vs stateless JWTs, OAuth 2.0 PKCE flow, and mitigating the top OWASP API Security flaws (BOLA, mass assignment, rate limits).', 'backend', '["authentication","jwt","oauth2","owasp","security"]', NULL, 'published', '2026-12-03T10:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Backend Engineering Essentials', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Use **short-lived JWTs (5–15m) + rotating HttpOnly Refresh Tokens** (or Redis opaque sessions) for auth, and verify **object-level ownership (`ownerId == callerId`)** on every endpoint to defeat OWASP #1 API bug: **BOLA**.

## Sessions vs JWTs

| Dimension | Stateful Server Session (Redis) | Stateless Signed JWT (`RS256` / `ES256`) |
| :--- | :--- | :--- |
| **Instant Revocation** | Immediate (`DEL session:xyz`) | Hard until `exp` expires (keep `exp` short!) |
| **Microservice Verification** | Calls auth/Redis store | Local cryptographic signature check (offline) |
| **Payload Size** | Tiny opaque ID cookie | Larger `Authorization: Bearer ...` header |

```mermaid
flowchart LR
    Client["Browser / Mobile App"] -->|"1. Auth Code + PKCE Challenge"| Auth["Identity Provider (OIDC)"]
    Auth -->|"2. Short Access JWT + Refresh Token"| Client
    Client -->|"3. Bearer JWT"| API["Resource API (Verify Sig + Check BOLA Owner)"]
```

## OWASP API Security Top 10 Essentials

1. **API1 — Broken Object Level Authorization (BOLA / IDOR)**: Never trust `GET /orders/{orderId}` just because the JWT is valid! Always enforce `WHERE id = :orderId AND customer_id = :authenticatedUserId`.
2. **API3 — Broken Object Property Authorization (Mass Assignment)**: Never bind JPA `@Entity` classes directly to `@RequestBody`; bind explicit DTO `record`s containing only allowed fields (`role` / `isAdmin` excluded!).
3. **API4 — Unrestricted Resource Consumption**: Bound request payload sizes, pagination `pageSize` max (`<= 100`), and enforce rate limiting (see [Designing a Distributed Rate Limiter](/posts/designing-distributed-rate-limiter)).

```java
// Enforce object-level ownership directly inside the query
public OrderResponse getCustomerOrder(UUID orderId, UUID authenticatedCustomerId) {
    return orderRepo.findByIdAndCustomerId(orderId, authenticatedCustomerId)
            .map(OrderResponse::from)
            .orElseThrow(() -> new OrderNotFoundException(orderId));
}
```

## Recommended Sources

- [OWASP API Security Top 10 (2023)](https://owasp.org/API-Security/editions/2023/en/0x11-t10/)
- [OAuth 2.0 Security Best Current Practice (RFC 9700)](https://datatracker.ietf.org/doc/html/rfc9700)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('backend-part-3-caching-redis-invalidation-rate-limiting', 'Backend Engineering Essentials (Part 3): Redis Caching, Stampede Defense & Rate Limiting', 'Choosing Cache-Aside vs Write-Through, preventing thundering-herd cache stampedes with singleflight + jittered TTLs, and Redis data structure patterns.', 'backend', '["redis","caching","rate-limiting","performance"]', NULL, 'published', '2026-12-03T10:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Backend Engineering Essentials', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** **Cache-Aside** is the safest default pattern for relational backends: read Redis first, compute from DB on miss, write back with a **jittered TTL**, and coalesce hot-key misses to stop cache stampedes.

## Caching Strategies Compared

| Strategy | Read Path | Write Path | Risk / Sweet Spot |
| :--- | :--- | :--- | :--- |
| **Cache-Aside (Lazy)** | Check Redis -> DB on miss -> Set TTL | Write DB + `DEL` cache key | Best default; brief stale window on concurrent write |
| **Write-Through** | Read Redis | Write Redis + DB synchronously | Strong cache freshness; higher write latency |
| **Write-Behind (Back)** | Read Redis | Write Redis -> async batch DB | Extreme write speed, **risk of data loss** on Redis crash |

```mermaid
flowchart LR
    Read["GET Product"] --> Hit{"Redis Hit?"}
    Hit -- Yes --> Fast["Return < 1ms"]
    Hit -- No --> Lock["Singleflight / Coalesce Miss"]
    Lock --> DB[("Query PostgreSQL")]
    DB --> Set["SET key + Base TTL + Random Jitter"]
```

## Three Classic Cache Failure Modes & Fixes

1. **Cache Stampede (Thundering Herd)**: Add `10–20%` random jitter to TTLs (`ttl + random(0, 60s)`) and coalesce concurrent misses per key.
2. **Cache Penetration (Non-Existent IDs)**: Cache negative sentinel misses (`"__NULL__"`) with a short `30s` TTL or check a Bloom Filter so bad IDs don''t hammer Postgres.
3. **Eviction Policy**: Configure Redis `maxmemory-policy allkeys-lru` (or `volatile-lru`) so Redis never crashes with OOM when memory fills.

For distributed rate limiting with Redis Lua Token Buckets, check out [Designing a Distributed Rate Limiter](/posts/designing-distributed-rate-limiter) and [System Design Field Guide](/books/system-design-field-guide).

## Recommended Sources

- [Redis Official Docs — Caching Patterns & Eviction](https://redis.io/docs/latest/develop/use/patterns/)
- [Baeldung — Spring Boot Cache with Redis](https://www.baeldung.com/spring-boot-redis-cache)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('backend-part-4-background-jobs-scheduling-graceful-shutdown', 'Backend Engineering Essentials (Part 4): Background Jobs, Distributed Cron & Graceful Shutdown', 'Preventing duplicate cron runs across Kubernetes replicas with ShedLock and draining in-flight HTTP/Kafka work cleanly on SIGTERM.', 'backend', '["background-jobs","shedlock","graceful-shutdown","spring-boot"]', NULL, 'published', '2026-12-03T10:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Backend Engineering Essentials', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** When scaling to $N$ backend pods, plain `@Scheduled` jobs run **$N$ times concurrently**—guard them with distributed locking (**ShedLock**) and enable **graceful shutdown** so Kubernetes rolling deploys never drop in-flight requests.

## Distributed Scheduling with ShedLock

If you run 5 pods of `BillingService` with `@Scheduled(cron = "0 0 2 * * *")`, all 5 pods generate invoices at 2:00 AM! **ShedLock** acquires an atomic lease row in PostgreSQL or Redis so exactly one pod runs the job:

```java
@Scheduled(cron = "0 */5 * * * *")
@SchedulerLock(name = "reconcilePendingPayments", lockAtLeastFor = "1m", lockAtMostFor = "4m")
public void reconcilePendingPayments() {
    reconciliationService.runBatch();
}
```

```mermaid
sequenceDiagram
    autonumber
    participant K8s as "Kubernetes"
    participant LB as "Service Endpoints"
    participant Pod as "Spring Boot Pod"
    K8s->>Pod: "Send SIGTERM"
    K8s->>LB: "Remove Pod IP from Endpoints"
    Pod->>Pod: "Stop accepting new HTTP / Kafka polls"
    Pod->>Pod: "Finish in-flight TXs (up to 30s)"
    Pod-->>K8s: "Exit 0 cleanly"
```

## Graceful Shutdown in Spring Boot + Kubernetes

Abrupt `SIGKILL` kills mid-flight HTTP responses and database transactions. Enable graceful draining in `application.yml` and align Kubernetes `terminationGracePeriodSeconds`:

```yaml
server:
  shutdown: graceful
spring:
  lifecycle:
    timeout-per-shutdown-phase: 25s
```

## Key Pitfalls & Takeaways

- Set `terminationGracePeriodSeconds` in your Kubernetes Pod spec slightly **higher** (e.g., `35s`) than Spring''s `timeout-per-shutdown-phase` (`25s`), and add a short `preStop: sleep 5` hook so `kube-proxy`/Ingress stops routing new traffic before the server closes sockets.

## Recommended Sources

- [Spring Boot Reference — Graceful Shutdown](https://docs.spring.io/spring-boot/reference/web/graceful-shutdown.html)
- [ShedLock GitHub Documentation](https://github.com/lukas-krecan/ShedLock)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('beyond-cpu-utilization-using-psi-to-diagnose-kubernetes-resource-contention', 'Beyond CPU Utilization: Using PSI to Diagnose Kubernetes Resource Contention', 'I work on latency-sensitive AI inference services, where understanding why
requests slow down matters. CPU utilization is one of the first things I check
when investigating perform', 'devops', '["radar"]', NULL, 'published', '2026-12-04T08:37:57.088Z', '2026-12-04T08:37:57.088Z', 2, '[]', 0, NULL, NULL, 'en', NULL, 'https://kubernetes.io/blog/2026/12/01/using-psi-to-diagnose-kubernetes-resource-contention/', 'Kubernetes Blog', 1, '> [!NOTE]
> **Source:** [Kubernetes Blog](https://kubernetes.io/blog/2026/12/01/using-psi-to-diagnose-kubernetes-resource-contention/) · **Topic:** `DevOps` · **Published:** Dec 2, 2026

## Overview

I work on latency-sensitive AI inference services, where understanding why
requests slow down matters. CPU utilization is one of the first things I check
when investigating performance issues. But it doesn''t tell me whether workloads
are waiting for CPU time.

 That distinction made me interested in Linux Pressure Stall Information (PSI).
A node can be fully utilized with two tasks running on two CPUs, or with six
tasks competing for those same CPUs. CPU utilization looks similar in both
cases, but the amount of waiting can be very different.

 PSI measures that waiting. Kubernetes exposes PSI through the kubelet, and the
metrics are
 stable from Kubernetes v1.36 .

 I wanted to see the difference for myself, so I ran the same workload in two
configurations on a Kubernetes node restricted to two CPUs. In both runs,
 kubectl top showed the node using 2001m of CPU, meaning both CPUs were f

## Key Metadata

- **Focus Area:** DevOps
- **Detected Tags:** `DevOps`
- **Origin Link:** [Read full article on Kubernetes Blog](https://kubernetes.io/blog/2026/12/01/using-psi-to-diagnose-kubernetes-resource-contention/)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('data-contracts', 'Data Contracts', 'Data contracts are a way to describe the contents and guarantees of
 datasets. Simon Harrer and Arif Wider
 describe in detail what they are and how to use them. They apply practic', 'system-design', '["radar"]', NULL, 'published', '2026-12-04T09:32:23.179Z', '2026-12-04T09:32:23.179Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://martinfowler.com/articles/data-contracts.html', 'Martin Fowler', 1, '> [!NOTE]
> **Source:** [Martin Fowler](https://martinfowler.com/articles/data-contracts.html) · **Topic:** `System Design` · **Published:** Nov 18, 2026 · **Author:** Martin Fowler
 martin@martinfowler.com
 https://martinfowler.com

## Overview

Data contracts are a way to describe the contents and guarantees of
 datasets. Simon Harrer and Arif Wider
 describe in detail what they are and how to use them. They apply practices
 from API design to data by treating them as data-providing services - such
 as data products - whose interfaces we want to define as clearly as
 possible. This approach significantly increases the robustness of
 large-scale data landscapes, and gives both people and AI agents the
 explicit, trustworthy metadata they need to work with data autonomously,
 which is why more and more enterprises are adopting them.

 more…

## Key Metadata

- **Focus Area:** System Design
- **Detected Tags:** `System Design`
- **Origin Link:** [Read full article on Martin Fowler](https://martinfowler.com/articles/data-contracts.html)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('database-part-1-relational-modeling-normalization-indexing', 'Database Engineering Fundamentals (Part 1): Modeling, Normalization & Indexing', 'Balancing 3NF normalization vs selective denormalization, composite index leftmost-prefix rules, and PostgreSQL B-Tree, GIN, GiST & BRIN indexes.', 'database', '["postgresql","indexing","b-tree","sql","schema-design"]', NULL, 'published', '2026-12-03T07:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Database Engineering Fundamentals', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Normalize OLTP writes (3NF) to prevent update anomalies, place **equality columns before range columns** in composite indexes, and choose PostgreSQL''s B-Tree, GIN, GiST, or BRIN index to match the data access pattern.

## Normalization vs Selective Denormalization

- **3NF Normalization** eliminates duplicate state (each entity attribute depends solely on its primary key)—keep OLTP transactional tables normalized.
- **Selective Denormalization** (storing `order_total_cents` or read-model snapshots) speeds up read-heavy dashboards without multi-table joins, at the cost of syncing updates.

## PostgreSQL Index Types

| Index Type | Best For | Example Query |
| :--- | :--- | :--- |
| **B-Tree** (default) | Equality, ranges, sorting | `WHERE tenant_id = $1 AND created_at >= $2 ORDER BY created_at` |
| **GIN** | Multi-element values (`JSONB`, arrays, full-text `tsvector`) | `WHERE tags @> ARRAY[''java'']` |
| **GiST** | Geospatial (`PostGIS`), overlapping date/numeric ranges | `WHERE availability && daterange($1, $2)` |
| **BRIN** | Huge append-only tables correlated with physical disk order | `WHERE logged_at > now() - interval ''1 day''` on 1B+ rows |

```mermaid
flowchart LR
    Idx["Composite Index (tenant_id, status, created_at)"] --> Eq["1. Equality Filters First (tenant_id, status)"]
    Eq --> Range["2. Range / Sort Column Last (created_at > X)"]
    Range --> Cover["3. INCLUDE (total_cents) -> Index-Only Scan"]
```

## Composite Index Leftmost-Prefix Rule

An index `CREATE INDEX idx_orders ON orders (tenant_id, status, created_at DESC) INCLUDE (total_cents)` serves queries filtering `(tenant_id)` or `(tenant_id, status)` efficiently—**not** queries filtering only on `created_at`.

```sql
-- Partial covering index: only indexes active pending rows, saving RAM & disk!
CREATE INDEX idx_orders_active_queue
    ON orders (tenant_id, created_at DESC)
    INCLUDE (total_cents)
    WHERE status = ''PENDING'';
```

## Recommended Sources

- [PostgreSQL Official Docs — Index Types](https://www.postgresql.org/docs/current/indexes-types.html)
- [Use The Index, Luke — Composite & Covering Indexes](https://use-the-index-luke.com/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('database-part-2-acid-isolation-levels-mvcc', 'Database Engineering Fundamentals (Part 2): ACID, Isolation Levels & PostgreSQL MVCC', 'How SQL isolation levels prevent dirty, non-repeatable, and phantom reads, and how PostgreSQL MVCC (xmin/xmax + VACUUM) runs non-blocking reads.', 'database', '["acid","mvcc","postgresql","transactions","cmu-15-445"]', NULL, 'published', '2026-12-03T07:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Database Engineering Fundamentals', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** PostgreSQL readers never block writers (and vice versa) thanks to **MVCC** snapshots (`xmin`/`xmax` tuple versions). Pick the isolation level (`Read Committed`, `Repeatable Read`, `Serializable`) that protects your invariants.

## SQL Isolation Levels & Read Anomalies

| Isolation Level | Dirty Read | Non-Repeatable Read | Phantom Read | PostgreSQL Behavior |
| :--- | :--- | :--- | :--- | :--- |
| **Read Committed** (Postgres default) | Prevented | Possible | Possible | Fresh snapshot per **SQL statement** |
| **Repeatable Read** | Prevented | Prevented | Prevented (in Postgres!) | Single snapshot for entire **transaction**; fails concurrent write conflicts (`40001`) |
| **Serializable** | Prevented | Prevented | Prevented | Serializable Snapshot Isolation (SSI); retries required on serialization error |

```mermaid
flowchart LR
    Tx1["TX 100: UPDATE balance = 500"] --> Old["Tuple v1 (xmin=80, xmax=100 -> Dead after commit)"]
    Tx1 --> New["Tuple v2 (xmin=100, xmax=NULL -> Visible to new TX)"]
    Old -->|Reclaimed later| Vacuum["Autovacuum Cleans Dead Tuples"]
```

## Inside PostgreSQL MVCC & `VACUUM`

Instead of overwriting rows in place, PostgreSQL stamps each physical tuple with `xmin` (creating transaction ID) and `xmax` (deleting/updating transaction ID). An `UPDATE` marks the old tuple `xmax = current_txid` and writes a brand-new tuple!

- **Why `VACUUM` matters**: Without **Autovacuum**, dead tuple versions pile up ("table bloat"), slowing sequential scans and risking transaction ID wraparound.
- **Avoid Lost Updates in `Read Committed`**: Never read `balance` in Java, add `$10`, and `UPDATE SET balance = :newVal`. Use atomic SQL (`SET balance = balance + 10`) or `SELECT ... FOR UPDATE`!

```sql
BEGIN;
SELECT balance_cents FROM accounts WHERE account_id = $1 FOR UPDATE;
-- Safe row-level exclusive lock until COMMIT
UPDATE accounts SET balance_cents = balance_cents - 5000
WHERE account_id = $1 AND balance_cents >= 5000;
COMMIT;
```

## Recommended Sources

- [PostgreSQL Official Docs — Concurrency Control (MVCC)](https://www.postgresql.org/docs/current/mvcc.html)
- [CMU 15-445/645 — Database Systems (Andy Pavlo)](https://15445.courses.cs.cmu.edu/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('database-part-3-query-plans-explain-analyze-tuning', 'Database Engineering Fundamentals (Part 3): Query Plans, EXPLAIN ANALYZE & SQL Tuning', 'Decoding PostgreSQL EXPLAIN (ANALYZE, BUFFERS), spotting bad row estimates, Nested Loop vs Hash Joins, and replacing slow OFFSET pagination.', 'database', '["postgresql","query-optimization","explain-analyze","pagination"]', NULL, 'published', '2026-12-03T07:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Database Engineering Fundamentals', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Never guess why SQL is slow—run `EXPLAIN (ANALYZE, BUFFERS)` to compare estimated vs actual row counts, spot unexpected `Seq Scan`s, and replace `OFFSET 100000` with **keyset (cursor) pagination**.

## Reading `EXPLAIN (ANALYZE, BUFFERS)`

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, status, total_cents
FROM orders
WHERE customer_id = ''a4f1...''
ORDER BY created_at DESC
LIMIT 20;
```

What senior engineers inspect immediately:
1. **Estimated vs Actual Rows**: Wildly inaccurate `rows=` estimates point to stale table statistics (`ANALYZE orders;`) or correlated columns needing extended `CREATE STATISTICS`.
2. **Buffers (`shared hit` vs `read`)**: `hit` = served from RAM/shared buffers; `read` = cold disk I/O.
3. **Scan & Join Operators**:
   - **Index Only Scan** (fastest) > **Index Scan** > **Bitmap Index Scan** > **Seq Scan** (good only on tiny tables or reading >15–20% of rows).
   - **Nested Loop** wins for small outer inputs + indexed inner lookups; **Hash Join** wins for large unsorted joins; **Merge Join** wins when both sides are pre-sorted.

```mermaid
flowchart LR
    SlowSQL["Slow SQL Query"] --> Explain["Run EXPLAIN (ANALYZE, BUFFERS)"]
    Explain --> BadEst{"Rows Estimate Off > 10x?"}
    BadEst -- Yes --> Analyze["Run ANALYZE / Fix Non-Sargable Predicate"]
    BadEst -- No --> SeqScan{"Unexpected Seq Scan?"}
    SeqScan -- Yes --> Index["Add Composite / Covering Index"]
    SeqScan -- No --> Keyset["Replace Deep OFFSET with Keyset Cursor"]
```

## Avoid Non-Sargable Predicates & Deep `OFFSET`

- **Non-Sargable Bug**: `WHERE DATE(created_at) = ''2026-12-04''` disables your B-Tree index! Rewrite as a range: `WHERE created_at >= ''2026-12-04'' AND created_at < ''2026-12-05''`.
- **Keyset Pagination ($O(\log n)$)**: `OFFSET 50000` forces Postgres to read and discard 50,000 rows every call. Use a tuple cursor instead:

```sql
SELECT id, created_at, total_cents
FROM orders
WHERE tenant_id = $1
  AND (created_at, id) < ($2, $3)
ORDER BY created_at DESC, id DESC
LIMIT 20;
```

## Recommended Sources

- [PostgreSQL Official Docs — Using EXPLAIN](https://www.postgresql.org/docs/current/using-explain.html)
- [CMU 15-445 — Query Execution & Join Algorithms](https://15445.courses.cs.cmu.edu/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('database-part-4-replication-partitioning-sharding-sql-nosql', 'Database Engineering Fundamentals (Part 4): Replication, Sharding & SQL vs NoSQL', 'Scaling storage safely: Leader-Follower WAL replication, Postgres declarative partitioning, consistent-hashing sharding, and SQL vs NoSQL choice.', 'database', '["replication","sharding","partitioning","nosql","postgresql"]', NULL, 'published', '2026-12-03T07:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Database Engineering Fundamentals', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Exhaust indexing, connection pooling (PgBouncer), caching, and read replicas **before** sharding. Partitioning splits huge tables inside one node; sharding splits data horizontally across independent machines.

## Scaling Ladder: Don''t Shard Too Early

1. **Read Replicas (Leader-Follower Replication)**: Leader streams WAL changes to replicas. Offloads read-heavy analytics/feeds; watch **replication lag** (route read-your-own-writes back to Leader!).
2. **Table Partitioning (Single Instance)**: Declaratively split a 500M-row table by month (`PARTITION BY RANGE (created_at)`). Queries prune irrelevant partitions and dropping old months is an instant metadata drop instead of slow `DELETE`.
3. **Horizontal Sharding (Multi-Node)**: Distribute rows across independent shards by a high-cardinality shard key (`tenant_id`, `user_id`) so transactional queries stay single-shard (avoiding cross-shard JOINs and 2PC).

```mermaid
flowchart LR
    Step1["1. Query Tuning + Indexes"] --> Step2["2. PgBouncer Pool + Redis Cache"]
    Step2 --> Step3["3. Read Replicas + Table Partitioning"]
    Step3 -->|"Only if single primary write ceiling hit"| Step4["4. Horizontal Sharding by Tenant/User Key"]
```

## Choosing SQL vs NoSQL Objectively

| Workload Profile | Recommended Store | Why |
| :--- | :--- | :--- |
| Financial ledgers, orders, relational invariants | **PostgreSQL / MySQL** | Full ACID, constraints, rich joins, `JSONB` hybrid |
| Sub-millisecond caching, rate limits, leaderboards | **Redis** | In-memory atomic structures, sorted sets, Lua |
| High-write IoT / time-series logs across regions | **Cassandra / ScyllaDB** | Masterless LSM write throughput, tunable quorum |
| Flexible catalog documents / high read scale | **MongoDB / DynamoDB** | Predictable key-value/document partition scaling |

## Recommended Sources

- [PostgreSQL Docs — Table Partitioning & Replication](https://www.postgresql.org/docs/current/ddl-partitioning.html)
- [System Design Primer — Sharding & Database Scaling](https://github.com/donnemartin/system-design-primer)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('designing-distributed-rate-limiter', 'Designing a Distributed Rate Limiter with Redis Lua & Token Buckets', 'How to protect multi-region APIs against burst traffic and race conditions using atomic Redis Lua scripts, sliding windows, and fail-open circuit breakers.', 'backend', '["redis","rate-limiting","distributed-systems","java"]', '/api/media/images/system-architecture-sample.svg', 'published', '2026-11-28T09:00:00.000Z', '2026-12-01T10:30:00.000Z', 3, '["Diagram","Code"]', 1, NULL, NULL, 'en', NULL, NULL, NULL, 0, 'Rate limiting looks simple on a single server: keep an in-memory counter per IP or API key and reject requests above the threshold. Once traffic spreads across dozens of API gateway pods behind a load balancer, local counters diverge and a naive `GET` followed by `SET` in Redis introduces race conditions.

![Distributed API Gateway and Redis Topology](/api/media/images/system-architecture-sample.svg)

## Why Naive Read-Modify-Write Breaks Under Concurrency

If two gateway pods read `remaining = 1` at the exact same millisecond, both pods allow the request and decrement to `0`. Under load spikes, a single key can easily leak 5–10× its quota.

```mermaid
sequenceDiagram
    autonumber
    participant C as Client
    participant GW as API Gateway
    participant R as Redis Cluster
    participant App as Upstream Service

    C->>GW: GET /v1/orders (API Key)
    GW->>R: EVALSHA token_bucket_sha key, capacity, rate, now
    alt Tokens Available >= 1
        R-->>GW: [allowed=1, remaining=14]
        GW->>App: Forward request
        App-->>GW: 200 OK
        GW-->>C: 200 OK + X-RateLimit-Remaining: 14
    else Bucket Empty
        R-->>GW: [allowed=0, retry_after_ms=420]
        GW-->>C: 429 Too Many Requests
    end
```

## Atomic Token Bucket in Redis Lua

Redis executes Lua scripts atomically on a single thread. By computing token refill inside Lua using `redis.call(''TIME'')`, every gateway pod shares a consistent clock source without clock skew.

```lua
-- KEYS[1]: bucket key (e.g., rl:apikey:42)
-- ARGV[1]: max capacity
-- ARGV[2]: refill rate (tokens per second)
-- ARGV[3]: requested tokens (usually 1)
local key = KEYS[1]
local capacity = tonumber(ARGV[1])
local refill_rate = tonumber(ARGV[2])
local requested = tonumber(ARGV[3])

local time = redis.call("TIME")
local now_ms = tonumber(time[1]) * 1000 + math.floor(tonumber(time[2]) / 1000)

local bucket = redis.call("HMGET", key, "tokens", "last_refill")
local tokens = tonumber(bucket[1])
local last_refill = tonumber(bucket[2])

if tokens == nil then
  tokens = capacity
  last_refill = now_ms
else
  local elapsed_sec = math.max(0, (now_ms - last_refill) / 1000.0)
  tokens = math.min(capacity, tokens + elapsed_sec * refill_rate)
  last_refill = now_ms
end

local allowed = 0
if tokens >= requested then
  tokens = tokens - requested
  allowed = 1
end

redis.call("HMSET", key, "tokens", tokens, "last_refill", last_refill)
local ttl_sec = math.ceil(capacity / refill_rate) * 2
redis.call("EXPIRE", key, ttl_sec)

return { allowed, math.floor(tokens) }
```

## Fail-Open Decision Path in Production

> [!WARNING]
> Never let a Redis timeout turn into a global outage for every customer. Rate limiters are defensive infrastructure: when Redis latency crosses your budget (for example, `> 15ms`), fail open and log an alert while falling back to a generous local per-pod limiter.

```mermaid
flowchart TD
    Req[Incoming API Request] --> CheckL1{Blocked in Local Deny Cache?}
    CheckL1 -- Yes --> Reject429[Return 429 Immediately]
    CheckL1 -- No --> CallRedis[Call Redis EVALSHA timeout=15ms]
    CallRedis -- Allowed --> Allow[Forward to Upstream]
    CallRedis -- Denied --> CacheDeny[Cache Local Deny for 200ms] --> Reject429
    CallRedis -- Redis Timeout --> Fallback[Log Metric + Local Emergency Limiter] --> Allow
```

### Java Gateway Integration Sketch

```java
public record RateLimitDecision(boolean allowed, long remaining) {}

public RateLimitDecision checkQuota(String apiKey, int capacity, double refillPerSec) {
    try {
        List<Long> result = redisTemplate.execute(
            tokenBucketScript,
            List.of("rl:" + apiKey),
            String.valueOf(capacity),
            String.valueOf(refillPerSec),
            "1"
        );
        if (result == null || result.size() < 2) {
            return new RateLimitDecision(true, capacity);
        }
        return new RateLimitDecision(result.get(0) == 1L, result.get(1));
    } catch (Exception ex) {
        meterRegistry.counter("ratelimiter.redis.fallback").increment();
        return new RateLimitDecision(true, 1);
    }
}
```

> [!TIP]
> Return standard `RateLimit-Limit`, `RateLimit-Remaining`, and `Retry-After` headers so well-behaved SDK clients back off cleanly instead of hammering your edge.
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('devops-part-1-linux-containers-docker-internals', 'DevOps & SRE Playbook (Part 1): Linux Containers & Multi-Stage Dockerfiles', 'How Linux namespaces, cgroups, and OverlayFS power Docker containers, plus lean multi-stage Java/Node builds running as non-root.', 'devops', '["docker","containers","linux","security"]', NULL, 'published', '2026-12-03T04:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'DevOps & SRE Playbook', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Containers are isolated Linux processes—not mini-VMs—powered by **namespaces** (what a process sees), **cgroups** (how much CPU/RAM it can use), and **OverlayFS** layered images.

## What Actually Makes a Container?

Unlike Virtual Machines that run a full guest OS kernel over a hypervisor, containers share the host Linux kernel:
- **Linux Namespaces** isolate visibility (`PID`, `NET`, `MNT`, `IPC`, `UTS`, `USER`).
- **Control Groups (cgroups v2)** enforce resource ceilings (`memory.max`, CPU quotas).
- **OverlayFS (Union Filesystem)** stacks immutable read-only image layers beneath one thin writable container layer.

```mermaid
flowchart LR
    Code["Source + Maven/NPM"] --> Stage1["Stage 1: Builder Image (JDK / Toolchain)"]
    Stage1 -->|"Copy compiled JAR only"| Stage2["Stage 2: Distroless / JRE Alpine Runtime"]
    Stage2 --> User["Run as Non-Root UID 1001"]
```

## Production Multi-Stage Dockerfile (Java Spring Boot)

Layer dependencies before application bytecode so CI builds reuse cached layers, and drop compilers/shells from the final image:

```dockerfile
# Stage 1: Build
FROM eclipse-temurin:21-jdk-alpine AS build
WORKDIR /app
COPY pom.xml .
COPY .mvn .mvn
COPY mvnw .
RUN ./mvnw dependency:go-offline
COPY src src
RUN ./mvnw package -DskipTests

# Stage 2: Minimal Runtime
FROM gcr.io/distroless/java21-debian12:nonroot
WORKDIR /app
COPY --from=build /app/target/app.jar app.jar
EXPOSE 8080
USER nonroot
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75.0", "-jar", "app.jar"]
```

## Key Pitfalls & Takeaways

- **Never run as `root` inside containers**: Use `USER nonroot` (or UID `1000+`) to cut blast radius on container escapes.
- **Keep `.dockerignore` clean**: Exclude `.git`, `node_modules`, and `target/` so build contexts stay tiny.
- **Avoid `:latest` tags**: Pin explicit base digests or version tags for reproducible rollbacks.

## Recommended Sources

- [Docker Docs — Multi-Stage Builds & Best Practices](https://docs.docker.com/build/building/multi-stage/)
- [GoogleContainerTools — Distroless Images](https://github.com/GoogleContainerTools/distroless)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('devops-part-2-cicd-gitops-zero-downtime-deployments', 'DevOps & SRE Playbook (Part 2): CI/CD, GitOps & Zero-Downtime Deployments', 'Designing fast CI/CD pipelines, pull-based GitOps with Argo CD, and comparing Rolling, Blue/Green, and Canary deployment strategies.', 'devops', '["cicd","gitops","canary","argo-cd"]', NULL, 'published', '2026-12-03T04:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'DevOps & SRE Playbook', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Keep CI fast (lint, unit/Testcontainers tests, immutable image tag), let **GitOps** pull desired state into Kubernetes, and roll out safely with Rolling, Blue/Green, or Canary releases.

## CI vs CD & Push vs GitOps Pull

1. **Continuous Integration (CI)**: Every commit runs static checks, unit/integration tests, vulnerability scans, and publishes an immutable artifact tagged with the Git SHA (`app:a1b2c3d`).
2. **GitOps (Pull-Based CD)**: Instead of giving GitHub Actions direct cluster-admin credentials (`kubectl apply`), an in-cluster controller (**Argo CD** or **Flux**) watches a Git manifests repo and reconciles drift automatically.

```mermaid
flowchart LR
    Dev["Git Push"] --> CI["CI: Test + Build Image SHA"]
    CI --> Reg["Container Registry"]
    CI -->|"Update Image Tag"| GitOpsRepo["GitOps Config Repo"]
    Argo["Argo CD (In-Cluster)"] -->|Pull & Sync| K8s["Kubernetes Cluster"]
```

## Deployment Strategies Compared

| Strategy | Traffic Shift | Rollback Speed | Cost / Infra Overhead | Best For |
| :--- | :--- | :--- | :--- | :--- |
| **Rolling Update** | Gradual pod replacement | Medium (re-roll old pods) | Low (1 extra surge pod) | Standard stateless microservices |
| **Blue / Green** | Instant router/LB flip | Instant (flip LB back) | High (2× capacity briefly) | Strict instant cutover or DB compat check |
| **Canary** | 5% -> 25% -> 100% by metrics | Fast (halt traffic weight) | Low–Medium (ingress/mesh) | High-risk APIs checking error/latency SLOs |

## Key Pitfalls & Takeaways

- **Backward-Compatible DB Migrations**: When running Rolling or Canary deployments, v1 and v2 run concurrently—always use the **Expand-and-Contract** pattern (add nullable column -> deploy v2 -> backfill -> drop old column later).

## Recommended Sources

- [Argo CD Docs — GitOps Principles](https://argo-cd.readthedocs.io/en/stable/)
- [Kubernetes Docs — Deployments & Rolling Updates](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('devops-part-3-observability-logs-metrics-traces-otel', 'DevOps & SRE Playbook (Part 3): Observability (Logs, Metrics, Traces & OpenTelemetry)', 'Connecting structured JSON logs, Prometheus RED metrics, and distributed traces with W3C Trace Context and the OpenTelemetry Collector.', 'devops', '["observability","opentelemetry","prometheus","tracing"]', NULL, 'published', '2026-12-03T04:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'DevOps & SRE Playbook', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** **Metrics** tell you *something is broken*, **Traces** tell you *where latency/errors happen across hops*, and **Logs** tell you *why*—unified by **OpenTelemetry** and a shared `traceId`.

## The Three Pillars of Observability

| Pillar | What It Captures | Best Metric Pattern | Storage / Tooling |
| :--- | :--- | :--- | :--- |
| **Metrics** | Cheap numeric time-series aggregations | **RED** (**R**ate, **E**rrors, **D**uration) & **USE** | Prometheus, VictoriaMetrics, Grafana |
| **Traces** | End-to-end request spans across services | W3C `traceparent` header propagation | Jaeger, Grafana Tempo |
| **Logs** | High-detail structured JSON events | Always attach `traceId` & `spanId` | Loki, OpenSearch / Elasticsearch |

```mermaid
flowchart LR
    SvcA["Service A (OTel SDK / Agent)"] -->|OTLP| Coll["OpenTelemetry Collector"]
    SvcB["Service B (Propagated traceparent)"] -->|OTLP| Coll
    Coll --> Prom["Metrics -> Prometheus"]
    Coll --> Tempo["Traces -> Tempo / Jaeger"]
    Coll --> Loki["Logs -> Loki"]
```

## Cardinality Trap & Sampling

- **Never put unbounded IDs (`userId`, `orderId`, `requestId`) into Prometheus metric labels!** High-cardinality labels explode time-series memory and crash Prometheus. Put high-cardinality IDs in **Logs** and **Trace span attributes** instead.
- **Trace Sampling**: At high QPS, use head or tail-based sampling (`5%` baseline + `100%` of errors and slow >1s requests) in the OTel Collector.

```yaml
# OpenTelemetry Collector Pipeline Snippet
receivers:
  otlp:
    protocols:
      grpc: {}
processors:
  batch: {}
exporters:
  otlp/tempo:
    endpoint: tempo:4317
service:
  pipelines:
    traces:
      receivers: [otlp]
      processors: [batch]
      exporters: [otlp/tempo]
```

## Recommended Sources

- [OpenTelemetry Official Documentation](https://opentelemetry.io/docs/)
- [Prometheus Best Practices — Instrumentation & Labels](https://prometheus.io/docs/practices/instrumentation/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('devops-part-4-google-sre-sli-slo-error-budgets', 'DevOps & SRE Playbook (Part 4): Google SRE (SLIs, SLOs, Error Budgets & Postmortems)', 'Applying Google''s Site Reliability Engineering framework: defining SLIs/SLOs, managing error budgets, burn-rate alerts, and blameless postmortems.', 'devops', '["sre","sli","slo","error-budget","google-sre"]', NULL, 'published', '2026-12-03T04:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'DevOps & SRE Playbook', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Perfection is too expensive. Define user-centric **SLIs**, set realistic **SLOs** (like 99.9%), and use the remaining **Error Budget** ($100\% - \text{SLO}$) to balance shipping speed against reliability work.

## Google SRE Core Vocabulary

- **SLI (Service Level Indicator)**: A quantitative ratio of good events over total valid events (e.g., percentage of HTTP requests returning `< 500` under `300ms`).
- **SLO (Service Level Objective)**: The target percentage over a rolling window (e.g., `99.9%` over 30 days).
- **SLA (Service Level Agreement)**: The legal/business contract with financial penalties—always stricter internally (`SLO 99.95%`) than externally (`SLA 99.9%`) so you react before breaching contracts.
- **Error Budget**: $100\% - \text{SLO}$. For a 30-day $99.9\%$ SLO, your error budget is **$0.1\%$** ($\approx 43.2$ minutes of complete downtime or $0.1\%$ failed requests).

```mermaid
flowchart LR
    SLI["Measure SLI (Good / Total Requests)"] --> Budget{"Error Budget Healthy?"}
    Budget -- "Yes (Remaining > 0)" --> Ship["Ship Features Fast"]
    Budget -- "No (Burn Rate Spike / Exhausted)" --> Freeze["Freeze Releases -> Fix Reliability"]
```

## Multi-Window Burn-Rate Alerting

Paging engineers when CPU hits 80% creates alert fatigue. Instead, page **only when the Error Budget is burning rapidly**:
- **Fast burn (Page immediately)**: Consuming 2% of the 30-day budget in 1 hour (a `14.4×` burn rate).
- **Slow burn (Slack/Ticket)**: Consuming 5% of the budget over 6 hours.

## Blameless Postmortems

After a P1 outage, Google SRE prescribes **blameless postmortems**: assume engineers acted with the best information available at the time. Focus action items on **systemic safeguards** (missing timeouts, absent Canary checks, lack of rate limits), never blaming individuals.

## Recommended Sources

- [Google SRE Book — Service Level Objectives](https://sre.google/sre-book/service-level-objectives/)
- [Google SRE Workbook — Alerting on SLOs](https://sre.google/workbook/alerting-on-slos/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ds-part-1-arrays-strings-hashmaps', 'Data Structures Mastery (Part 1): Arrays, Strings, Hash Maps & Prefix Sums', 'Contiguous memory, dynamic array resizing, hash collision mechanics, and O(1) prefix-sum lookups mapped to classic LeetCode patterns.', 'data-structures', '["arrays","hash-map","prefix-sum","leetcode","java"]', NULL, 'published', '2026-12-03T01:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Data Structures Mastery', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Arrays give $O(1)$ cache-friendly index access, Hash Maps trade memory for $O(1)$ average key lookup, and Prefix Sums turn repeated range-sum queries from $O(n)$ into $O(1)$.

## Memory Layout & Access Intuition

Arrays store elements in contiguous memory, so the CPU prefetch line loads neighbors automatically (`O(1)` random read). Dynamic arrays (`ArrayList` in Java) double capacity on overflow, giving **amortized $O(1)$** appends. Hash Maps hash each key to a bucket index—handling collisions via chaining (linked lists / red-black trees in Java''s `HashMap`) or open addressing.

```mermaid
flowchart LR
    Key["Key: ''apple''"] --> Hash["hashCode() & Spread"]
    Hash --> Bucket["Bucket[i] = hash & (n - 1)"]
    Bucket --> Empty["Empty -> Insert Node"]
    Bucket --> Collision["Collision -> Chain / Treeify (>= 8)"]
```

## Complexity Cheat Sheet

| Structure / Technique | Access / Lookup | Insert / Append | Delete | Key Trade-off |
| :--- | :--- | :--- | :--- | :--- |
| **Static / Dynamic Array** | $O(1)$ by index | $O(1)$ amortized end; $O(n)$ middle | $O(n)$ | Fast CPU cache; costly mid-array shifts |
| **String (`StringBuilder`)** | $O(1)$ charAt | $O(1)$ amortized append | $O(n)$ | Java `String` is immutable—never concat in loops |
| **Hash Map / Hash Set** | $O(1)$ avg ($O(n)$ worst) | $O(1)$ avg | $O(1)$ avg | Unordered keys; extra memory for load factor (`0.75`) |
| **Prefix Sum Array** | $O(1)$ range query | $O(n)$ build | — | Static arrays only (use Fenwick/Segment Tree if mutable) |

## Practical Java Pattern: Prefix Sum + Hash Map

Counting subarrays summing to $k$ in $O(n)$ time (instead of $O(n^2)$ nested loops) uses the identity `prefix[j] - prefix[i] == k`:

```java
public int subarraySumEqualsK(int[] nums, int k) {
    Map<Integer, Integer> prefixCounts = new HashMap<>();
    prefixCounts.put(0, 1);
    int runningSum = 0, count = 0;

    for (int num : nums) {
        runningSum += num;
        count += prefixCounts.getOrDefault(runningSum - k, 0);
        prefixCounts.merge(runningSum, 1, Integer::sum);
    }
    return count;
}
```

## Must-Practice Problems & Pitfalls

- **Pitfall:** Using `+` on Java `String` inside a loop creates $O(n^2)$ temporary allocations—use `StringBuilder`.
- **LeetCode / NeetCode Classics:** *Two Sum*, *Contains Duplicate*, *Group Anagrams*, *Product of Array Except Self*, *Subarray Sum Equals K*, *Longest Consecutive Sequence*.

## Recommended Sources

- [GeeksforGeeks — Array & Hashing Tutorials](https://www.geeksforgeeks.org/array-data-structure/)
- [LeetCode — Arrays & Hashing Problem Set](https://leetcode.com/problemset/)
- [NeetCode Roadmap](https://neetcode.io/roadmap)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ds-part-2-linked-lists-stacks-queues', 'Data Structures Mastery (Part 2): Linked Lists, Stacks, Queues & Monotonic Deques', 'Pointer manipulation with slow/fast runners, O(1) LRU Cache with HashMap + Doubly Linked List, and monotonic stacks/queues for next-greater problems.', 'data-structures', '["linked-list","stack","queue","lru-cache","leetcode"]', NULL, 'published', '2026-12-03T01:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Data Structures Mastery', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Linked lists give $O(1)$ node splice/removal given a pointer; Stacks (LIFO) power parsing and monotonic span queries; Deques give $O(1)$ sliding-window min/max.

## How Pointer & LIFO/FIFO Structures Work

- **Singly / Doubly Linked List**: Nodes live anywhere on the heap connected by references. Pair a **dummy head/tail** node to eliminate null edge-cases during insertion/deletion, and use **Floyd''s Tortoise & Hare** (slow + fast pointers) for cycle detection and finding midpoints in $O(1)$ space.
- **Monotonic Stack / Deque**: Maintain elements in strictly increasing or decreasing order by popping dominated elements before pushing. Each element enters and leaves at most once, keeping total time **$O(n)$**.

```mermaid
flowchart LR
    Map["HashMap (Key -> Node ref)"] -->|O1 Lookup| Node["Doubly Linked Node"]
    Head["Dummy Head (Most Recent)"] <--> Node
    Node <--> Tail["Dummy Tail (Least Recent Evict)"]
```

## Complexity & Java Standard Library Choice

| Structure | Key Operations | Java Class | Why Prefer It |
| :--- | :--- | :--- | :--- |
| **Stack (LIFO)** | `push`, `pop`, `peek` in $O(1)$ | `ArrayDeque<T>` | Never use legacy synchronized `java.util.Stack` |
| **Queue (FIFO)** | `offer`, `poll`, `peek` in $O(1)$ | `ArrayDeque<T>` | Contiguous circular buffer, low GC overhead |
| **Doubly Linked List** | $O(1)$ splice/unlink with ref | Custom `Node` / `LinkedHashMap` | Essential for `O(1)` **LRU Cache** |

## Practical Java Pattern: Monotonic Decreasing Stack

Find how many days until a warmer temperature (*Daily Temperatures*) in $O(n)$ time:

```java
public int[] dailyTemperatures(int[] temps) {
    int[] waitDays = new int[temps.length];
    Deque<Integer> stack = new ArrayDeque<>(); // stores indices of unresolved days

    for (int i = 0; i < temps.length; i++) {
        while (!stack.isEmpty() && temps[i] > temps[stack.peek()]) {
            int prevDay = stack.pop();
            waitDays[prevDay] = i - prevDay;
        }
        stack.push(i);
    }
    return waitDays;
}
```

## Must-Practice Problems & Pitfalls

- **Pitfall:** Modifying `next` pointers while reversing a linked list before saving `next = curr.next` drops the rest of the list.
- **LeetCode / NeetCode Classics:** *Reverse Linked List*, *Linked List Cycle*, *LRU Cache*, *Valid Parentheses*, *Daily Temperatures*, *Sliding Window Maximum*.

## Recommended Sources

- [GeeksforGeeks — Linked List, Stack & Queue](https://www.geeksforgeeks.org/data-structures/)
- [LeetCode — Stack & Linked List Patterns](https://leetcode.com/tag/monotonic-stack/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ds-part-3-trees-bst-heaps-tries', 'Data Structures Mastery (Part 3): Trees, BSTs, Heaps & Tries', 'Mastering hierarchical data: DFS/BFS tree traversals, BST invariants, Min/Max Heap Top-K selection, and Trie prefix matching.', 'data-structures', '["trees","heap","trie","priority-queue","leetcode"]', NULL, 'published', '2026-12-03T01:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Data Structures Mastery', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Trees model recursion cleanly; Heaps find min/max or Top-K items in $O(n \log k)$; Tries match string prefixes in $O(L)$ independent of dictionary size.

## Choosing the Right Hierarchical Structure

1. **Binary Tree & BST**: In a BST, left subtree keys $<$ node $<$ right subtree keys, so **in-order traversal** yields sorted order. Unbalanced BSTs degrade to $O(n)$ skew; balanced variants (**AVL**, **Red-Black Trees** like Java `TreeMap`) enforce $O(\log n)$ height.
2. **Binary Heap (`PriorityQueue`)**: Complete binary tree stored inside an array (`parent = (i-1)/2`, `left = 2i+1`). Guarantees $O(1)$ peek of min/max and $O(\log n)$ insert/extract—never full sorting when you only need the top $k$.
3. **Trie (Prefix Tree)**: Each edge represents a character; shared prefixes collapse into shared paths for $O(\text{word length})$ autocomplete and IP routing.

```mermaid
flowchart TD
    Need["Hierarchical Query Need"] -->|Sorted range / Floor-Ceiling| BST["Balanced BST (TreeMap / Red-Black)"]
    Need -->|Running Min/Max or Top-K| Heap["Binary Heap (PriorityQueue)"]
    Need -->|String Prefix / Autocomplete| Trie["Trie (Prefix Tree)"]
```

## Complexity Cheat Sheet

| Structure | Search / Peek | Insert | Delete | Typical Use Case |
| :--- | :--- | :--- | :--- | :--- |
| **Balanced BST** | $O(\log n)$ | $O(\log n)$ | $O(\log n)$ | Ordered maps, range counts |
| **Binary Heap** | $O(1)$ peek | $O(\log n)$ | $O(\log n)$ pop | Dijkstra, Top-K, task schedulers |
| **Trie** | $O(L)$ word length | $O(L)$ | $O(L)$ | Autocomplete, word search, spellcheck |

## Practical Java Pattern: Top-K Frequent Elements with Min-Heap

Keep a Min-Heap of size $k$ so total runtime stays $O(n \log k)$ instead of $O(n \log n)$:

```java
public int[] topKFrequent(int[] nums, int k) {
    Map<Integer, Integer> freq = new HashMap<>();
    for (int n : nums) freq.merge(n, 1, Integer::sum);

    PriorityQueue<Integer> minHeap = new PriorityQueue<>(Comparator.comparingInt(freq::get));
    for (int key : freq.keySet()) {
        minHeap.offer(key);
        if (minHeap.size() > k) minHeap.poll();
    }
    return minHeap.stream().mapToInt(Integer::intValue).toArray();
}
```

## Must-Practice Problems & Pitfalls

- **Pitfall:** Always pass an explicit `Comparator` (or avoid `a - b` integer overflow—use `Integer.compare(a, b)`) when building Java `PriorityQueue`.
- **LeetCode / NeetCode Classics:** *Invert Binary Tree*, *Validate BST*, *Lowest Common Ancestor*, *Kth Largest Element*, *Find Median from Data Stream*, *Implement Trie*.

## Recommended Sources

- [GeeksforGeeks — Binary Tree, Heap & Trie](https://www.geeksforgeeks.org/binary-tree-data-structure/)
- [LeetCode — Tree & Heap Patterns](https://leetcode.com/tag/heap-priority-queue/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ds-part-4-graphs-dsu-segment-trees-bloom-filters', 'Data Structures Mastery (Part 4): Graphs, DSU, Segment Trees & Bloom Filters', 'Graph representations, Union-Find (DSU) with path compression, Segment Trees for mutable range queries, and Bloom Filters for probabilistic membership.', 'data-structures', '["graphs","union-find","segment-tree","bloom-filter","leetcode"]', NULL, 'published', '2026-12-03T01:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Data Structures Mastery', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Use Adjacency Lists for sparse graphs, DSU for near-$O(1)$ dynamic connectivity, Segment Trees for mutable range updates/queries, and Bloom Filters to skip expensive disk/DB lookups.

## Advanced Structures Every Senior Engineer Knows

1. **Graph Representations**: An **Adjacency List** (`List<List<int[]>>`) takes $O(V + E)$ space and wins for sparse real-world graphs; an **Adjacency Matrix** takes $O(V^2)$ space for dense graphs or $O(1)$ edge existence checks.
2. **Disjoint Set Union (Union-Find)**: Tracks connected components under dynamic edge merges. Combining **Path Compression** + **Union by Rank/Size** yields $O(\alpha(n)) \approx O(1)$ amortized operations.
3. **Segment Tree / Fenwick Tree (BIT)**: Answers range sum/min/max queries and point/range updates in **$O(\log n)$** when the array mutates dynamically.
4. **Bloom Filter**: A bit array + $k$ hash functions that tests membership in $O(k)$ time and tiny RAM. **Zero false negatives** (if a bit is 0, the key is definitely absent); configurable false-positive rate (used in RocksDB SSTables, CDNs, and duplicate URL filters).

```mermaid
flowchart LR
    Query["Membership Check: Key X"] --> Hash["k Hash Functions -> Bit Positions"]
    Hash --> Bits{"All k Bits == 1?"}
    Bits -- "No (Any bit is 0)" --> DefNo["Definitely NOT Present (Skip Disk I/O)"]
    Bits -- "Yes" --> Maybe["Probably Present -> Query Disk / DB"]
```

## Practical Java Pattern: Disjoint Set Union (DSU)

```java
class UnionFind {
    private final int[] parent;
    private final int[] rank;

    UnionFind(int n) {
        parent = new int[n];
        rank = new int[n];
        for (int i = 0; i < n; i++) parent[i] = i;
    }

    int find(int x) {
        if (parent[x] != x) parent[x] = find(parent[x]); // path compression
        return parent[x];
    }

    boolean union(int a, int b) {
        int ra = find(a), rb = find(b);
        if (ra == rb) return false; // already connected (cycle!)
        if (rank[ra] < rank[rb]) parent[ra] = rb;
        else if (rank[ra] > rank[rb]) parent[rb] = ra;
        else { parent[rb] = ra; rank[ra]++; }
        return true;
    }
}
```

## Must-Practice Problems & Pitfalls

- **Pitfall:** Using an Adjacency Matrix for $10^5$ nodes allocates $10^{10}$ cells and crashes with `OutOfMemoryError`.
- **LeetCode / NeetCode Classics:** *Redundant Connection*, *Number of Connected Components*, *Accounts Merge*, *Range Sum Query - Mutable* (Segment/Fenwick Tree).

## Recommended Sources

- [GeeksforGeeks — Disjoint Set & Segment Tree](https://www.geeksforgeeks.org/disjoint-set-data-structures/)
- [CP-Algorithms — Segment Tree & DSU](https://cp-algorithms.com/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('engineering-ai-discover', 'Engineering AI Discover', 'The challenges and decisions behind AI Discover’s intelligence layer

 By Varun Khaitan , Peng Ren , Gary Tang , Itay Teller , Atif Faheem , Nipun Kumar , Donnie DeBoer , Eduardo L', 'ai', '["radar","ai-agent","artificial-intelligence","harness-engineering","recommendation-system","llm"]', NULL, 'published', '2026-12-04T08:39:41.091Z', '2026-12-04T08:39:41.091Z', 2, '[]', 0, NULL, NULL, 'en', NULL, 'https://netflixtechblog.com/engineering-ai-discover-e244944cdc38?source=rss----2615bd06b42e---4', 'Netflix TechBlog', 1, '> [!NOTE]
> **Source:** [Netflix TechBlog](https://netflixtechblog.com/engineering-ai-discover-e244944cdc38?source=rss----2615bd06b42e---4) · **Topic:** `AI` · **Published:** Nov 18, 2026 · **Author:** Netflix Technology Blog

## Overview

The challenges and decisions behind AI Discover’s intelligence layer

 By Varun Khaitan , Peng Ren , Gary Tang , Itay Teller , Atif Faheem , Nipun Kumar , Donnie DeBoer , Eduardo Lundgren , Matteo Rinaldi , Raghav Bakshi

 We recently introduced AI Discover , a new tab in our TV app where a small group of members can try new ways to find something to watch. For years, our recommendations have worked in the background, inferring what a member might enjoy from their viewing history. AI Discover moves from that silent ranking toward steerable discovery. A member picks a theme, say “Quick Watches,” and gets a row of matching titles, a short note on why they fit and a few narrower themes to try next. From there, they can keep narrowing, head somewhere new or tune what they see.

 Building AI Discover raised a question many teams will recognize: how do you deliver a better member experience wi

## Key Metadata

- **Focus Area:** AI
- **Detected Tags:** `ai-agent`, `artificial-intelligence`, `harness-engineering`, `recommendation-system`, `llm`
- **Origin Link:** [Read full article on Netflix TechBlog](https://netflixtechblog.com/engineering-ai-discover-e244944cdc38?source=rss----2615bd06b42e---4)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('fragments-december-5', 'Fragments: December 5', 'I’ve been on vacation for most of the last couple of weeks, enjoying exploring the gardens of Japan. While gazing at the colorful display of Japanese maples, I’ve monitored the gro', 'ai', '["radar"]', NULL, 'published', '2026-12-05T18:28:25.909Z', '2026-12-05T18:28:25.909Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://martinfowler.com/fragments/2026-12-05.html', 'Martin Fowler', 1, '> [!NOTE]
> **Source:** [Martin Fowler](https://martinfowler.com/fragments/2026-12-05.html) · **Topic:** `AI` · **Published:** Dec 5, 2026 · **Author:** Martin Fowler
 martin@martinfowler.com
 https://martinfowler.com

## Overview

I’ve been on vacation for most of the last couple of weeks, enjoying exploring the gardens of Japan. While gazing at the colorful display of Japanese maples, I’ve monitored the growing saga about Jenson Huang and Nvidia and had some thoughts to share. However most of them were excellently expressed in this post from Henry Farrell

 Huang’s reinstatement marks the merging of the Trump administration’s lawlessness with Silicon Valley’s detestation for accountability, in a moment where there is massive popular resentment of how politicians and tech executives are putting themselves above the law. Silicon Valley may soon deeply regret its Pyrrhic victory.

 The disdain that American entrepreneurs have for rules and norms is hardly new, just consider the story of Cornelius Vanderbilt. But such kingly behavior from this administration and the techbros has provoked a backlash, and the techbro o

## Key Metadata

- **Focus Area:** AI
- **Detected Tags:** `AI`
- **Origin Link:** [Read full article on Martin Fowler](https://martinfowler.com/fragments/2026-12-05.html)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('fragments-november-20', 'Fragments: November 20', 'Marcus Borg recounts an experiment to investigate if healthy code was cheaper for agents to review .

 Between a typical unhealthy pull request (CodeHealth 2.8) and a typical healt', 'ai', '["radar"]', NULL, 'published', '2026-12-04T08:37:55.751Z', '2026-12-04T08:37:55.751Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://martinfowler.com/fragments/2026-11-20.html', 'Martin Fowler', 1, '> [!NOTE]
> **Source:** [Martin Fowler](https://martinfowler.com/fragments/2026-11-20.html) · **Topic:** `AI` · **Published:** Nov 21, 2026 · **Author:** Martin Fowler
 martin@martinfowler.com
 https://martinfowler.com

## Overview

Marcus Borg recounts an experiment to investigate if healthy code was cheaper for agents to review .

 Between a typical unhealthy pull request (CodeHealth 2.8) and a typical healthy one (9.7), that adds up to 22 to 35%.

 The measures of health come from CodeScene. The experiment looked at three LLMs, 465 pull requests on 246 open source repositories. Each pull request was put through a review and fix pipeline involving five agents. They also looked at which code smells led to increased costs: they highlighted Complex Method and Complex Conditional from the smells identified by CodeScene.

 Another drop of evidence that good quality code matters in agentic engineering.

  ❄                ❄                ❄                ❄                ❄

 Gergely Orosz:

 One usage for AI: for these 100-page-long terms-and-service agreements you NEED to agree to, to eg play the game / sign up for a 

## Key Metadata

- **Focus Area:** AI
- **Detected Tags:** `AI`
- **Origin Link:** [Read full article on Martin Fowler](https://martinfowler.com/fragments/2026-11-20.html)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('frontend-part-1-browser-rendering-dom-event-loop', 'Modern Frontend Engineering (Part 1): Browser Rendering Pipeline & JS Event Loop', 'How browsers turn HTML, CSS, and JavaScript into 60fps frames (DOM, CSSOM, Layout, Paint, Compositing) and how the Event Loop schedules microtasks vs macrotasks.', 'frontend', '["browser-internals","event-loop","dom","web-performance"]', NULL, 'published', '2026-12-03T03:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Modern Frontend Engineering', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Every visual update runs through `DOM + CSSOM -> Render Tree -> Layout -> Paint -> Composite`. Keeping animations on GPU-composited properties (`transform`, `opacity`) and keeping JS tasks under 50ms keeps frames smooth.

## The Critical Rendering Path

1. **DOM & CSSOM**: HTML parses incrementally into the DOM, while `<link rel="stylesheet">` is **render-blocking** until the CSSOM completes. `<script>` tags without `defer` or `async` pause HTML parsing.
2. **Render Tree**: Combines visible DOM nodes with computed styles (skipping `display: none`).
3. **Layout (Reflow)**: Computes exact `(x, y, width, height)` boxes.
4. **Paint & Composite**: Rasterizes layers and hands them to the GPU compositor. Animating `top`/`left` forces expensive **Layout + Paint** on every frame; animating `transform` and `opacity` runs purely on the **compositor thread**.

```mermaid
flowchart LR
    HTML["HTML -> DOM"] --> Tree["Render Tree"]
    CSS["CSS -> CSSOM"] --> Tree
    Tree --> Layout["Layout (Geometry)"]
    Layout --> Paint["Paint (Pixels / Layers)"]
    Paint --> Comp["GPU Composite"]
```

## JavaScript Event Loop: Microtasks vs Macrotasks

JavaScript executes synchronously on a single Call Stack. When the stack empties, the Event Loop drains **all** queued **Microtasks** (`Promise.then`, `queueMicrotask`, `MutationObserver`) before executing the next **Macrotask** (`setTimeout`, click handlers, I/O callbacks) or rendering a browser frame (`requestAnimationFrame`).

```typescript
console.log("1: sync start");
setTimeout(() => console.log("4: macrotask (setTimeout)"), 0);
Promise.resolve().then(() => console.log("3: microtask (Promise)"));
console.log("2: sync end");
// Output order: 1 -> 2 -> 3 -> 4
```

## Key Pitfalls & Takeaways

- **Layout Thrashing**: Reading `el.offsetHeight` immediately after mutating `el.style.width` inside a loop forces synchronous forced reflows—batch DOM reads before writes.
- **Long Tasks (> 50ms)**: Heavy synchronous JS blocks paint and input handling; break large work using `requestAnimationFrame` or `scheduler.yield()`.

## Recommended Sources

- [Google web.dev — Critical Rendering Path](https://web.dev/articles/critical-rendering-path/render-tree-construction)
- [MDN Web Docs — Event Loop & Concurrency](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Event_loop)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('frontend-part-2-react-nextjs-fiber-ssr-rsc', 'Modern Frontend Engineering (Part 2): React Fiber, Hydration, SSR & Server Components', 'How React Fiber reconciles UI trees, why hydration mismatches happen, and how Next.js App Router combines Streaming SSR with React Server Components.', 'frontend', '["react","nextjs","rsc","ssr","hydration"]', NULL, 'published', '2026-12-03T03:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Modern Frontend Engineering', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** React Fiber schedules interruptible UI reconciliation, Streaming SSR sends instant HTML before JS loads, and React Server Components (RSC) keep non-interactive data-fetching code off the client bundle completely.

## Rendering Architectures Compared

| Strategy | Where HTML Builds | JS Sent to Browser | Best For |
| :--- | :--- | :--- | :--- |
| **CSR (SPA)** | Client browser after JS loads | Entire app + deps | Logged-in heavy tools / canvases |
| **SSR + Hydration** | Server per request | Interactive component tree | Dynamic SEO pages, personalized feeds |
| **SSG / ISR** | Build time / background revalidation | Interactive component tree | Blogs, docs, marketing landing pages |
| **RSC + Streaming (Next.js App Router)** | Server Components on server; `''use client''` on client | Only `''use client''` islands | Content + app hybrids (cuts bundle size sharply) |

```mermaid
flowchart LR
    Req["Browser Request"] --> Server["Next.js Server (RSC)"]
    Server -->|"Stream HTML + Suspense Chunks"| Browser["Instant First Paint (LCP)"]
    Server -->|"Zero JS for Server Components"| Bundle["Small Client JS (''use client'' only)"]
    Bundle --> Hydrate["Selective Hydration"]
```

## React Fiber & Hydration Hygiene

- **Fiber & Keys**: React''s Fiber reconciler breaks rendering into work units and diffs lists by `key`. Using array indices as `key` on reordered lists causes subtle state corruption—always use stable domain IDs.
- **Hydration Mismatch**: Occurs when server-rendered HTML differs from the initial client render (e.g., reading `window.innerWidth`, `Date.now()`, or `Math.random()` directly during render, or nesting `<div>` inside `<p>`). Push browser-only reads inside `useEffect`.

```tsx
// Next.js App Router: Server Component fetches data with 0 client bundle cost
export default async function ArticlePage({ params }: { params: Promise<{ slug: string }> }) {
  const { slug } = await params;
  const article = await loadArticleFromDbOrFs(slug); // stays strictly on server

  return (
    <main>
      <h1>{article.title}</h1>
      <InteractiveLikeButton postId={article.id} /> {/* small ''use client'' island */}
    </main>
  );
}
```

## Key Takeaways

- Keep `''use client''` boundaries as small and close to interactive leaves as possible.
- Wrap slow async data dependencies in `<Suspense fallback={<Skeleton />}>` so fast above-the-fold UI streams immediately.

## Recommended Sources

- [React Official Docs — Server Components & Rendering](https://react.dev/reference/rsc/server-components)
- [Next.js Docs — Rendering & Composition Patterns](https://nextjs.org/docs/app/building-your-application/rendering)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('frontend-part-3-state-management-caching-data-fetching', 'Modern Frontend Engineering (Part 3): State Management, Caching & Data Fetching', 'Separating client UI state from server cache state, TanStack Query stale-while-revalidate, avoiding Context re-render storms, and optimistic updates.', 'frontend', '["state-management","react-query","caching","react"]', NULL, 'published', '2026-12-03T03:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Modern Frontend Engineering', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Most frontend state is actually **remote server cache**, not local UI state. Let specialized cache libraries (TanStack Query / SWR) handle deduplication, retries, and stale-while-revalidate instead of hand-rolling `useEffect` + Redux boilerplate.

## Four Distinct Types of Frontend State

1. **URL State**: Search filters, pagination, active tab—belongs in URL query params (`useSearchParams`) so links are shareable and survive refresh.
2. **Local UI State**: Modal open/closed, controlled input values—keep close to the component via `useState` / `useReducer`.
3. **Global Client State**: Theme preference, multi-step wizard—use lightweight selector stores (`Zustand`) rather than monolithic Context providers that re-render every consumer on any field change.
4. **Server Cache State**: Data owned by the backend API—requires caching, background refresh, request deduplication, and invalidation.

```mermaid
flowchart LR
    Comp["UI Component"] --> Cache{"TanStack Query Cache"}
    Cache -- "Fresh" --> Instant["Return Immediately"]
    Cache -- "Stale" --> StaleUI["Render Stale Data + Background Refetch"]
    StaleUI --> API["GET /api/posts"]
    API -->|Update Cache| Comp
```

## Practical Pattern: Optimistic Updates with Rollback

```tsx
const mutation = useMutation({
  mutationFn: (newTitle: string) => updatePostTitle(postId, newTitle),
  onMutate: async (newTitle) => {
    await queryClient.cancelQueries({ queryKey: ["post", postId] });
    const previous = queryClient.getQueryData(["post", postId]);
    queryClient.setQueryData(["post", postId], (old: Post) => ({ ...old, title: newTitle }));
    return { previous }; // snapshot for rollback
  },
  onError: (_err, _vars, ctx) => {
    if (ctx?.previous) queryClient.setQueryData(["post", postId], ctx.previous);
  },
  onSettled: () => queryClient.invalidateQueries({ queryKey: ["post", postId] }),
});
```

## Key Pitfalls & Takeaways

- **Pitfall:** Fetching data in `useEffect` without an `AbortController` causes race conditions when fast user clicks resolve out of order.
- **Pitfall:** Storing derived values (`filteredItems`) in `useState` creates sync bugs—compute derived state inline or with `useMemo` when genuinely expensive.

## Recommended Sources

- [React Official Docs — Managing State](https://react.dev/learn/managing-state)
- [TanStack Query Documentation](https://tanstack.com/query/latest/docs/framework/react/overview)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('frontend-part-4-core-web-vitals-bundling-security', 'Modern Frontend Engineering (Part 4): Core Web Vitals, Bundling & Web Security', 'Hitting Google''s Core Web Vitals (LCP < 2.5s, INP < 200ms, CLS < 0.1), bundle tree-shaking, and defending against XSS, CSRF, and broken CSP headers.', 'frontend', '["core-web-vitals","web-performance","web-security","xss","csrf"]', NULL, 'published', '2026-12-03T03:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Modern Frontend Engineering', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Measure real-user **LCP**, **INP**, and **CLS** (Google''s Core Web Vitals), split heavy libraries lazily, and enforce `HttpOnly` cookies + strict Content Security Policy (CSP) + zero unsanitized `innerHTML`.

## Core Web Vitals (Google `web.dev` Benchmarks)

| Metric | Measures | Good Target (p75) | Top Fix |
| :--- | :--- | :--- | :--- |
| **LCP** (Largest Contentful Paint) | Main hero content load time | `< 2.5s` | SSR/RSC HTML, `fetchPriority="high"` on hero image, AVIF/WebP, low TTFB |
| **INP** (Interaction to Next Paint) | Input responsiveness across session | `< 200ms` | Shrink client JS, break up >50ms tasks, debounce heavy filters |
| **CLS** (Cumulative Layout Shift) | Unexpected visual jumps | `< 0.1` | Always reserve `width`/`height` or `aspect-ratio`, preload self-hosted fonts |

```mermaid
flowchart LR
    CWV["Core Web Vitals"] --> LCP["LCP < 2.5s (Preload Hero + SSR)"]
    CWV --> INP["INP < 200ms (No Long JS Tasks)"]
    CWV --> CLS["CLS < 0.1 (Fixed Image & Font Boxes)"]
```

## Bundling & Code Splitting

Use ES Modules (`import { x } from ''lib''`) so bundlers (**Turbopack / Vite / Rollup**) can **tree-shake** unused exports, and lazy-load heavy optional panels (`const DiagramModal = dynamic(() => import(''./MermaidModal''))`) so initial page load stays tiny.

## Frontend Security Checklist

1. **XSS (Cross-Site Scripting)**: React escapes JSX text automatically, **unless** you pass untrusted input into `dangerouslySetInnerHTML` or `javascript:` URLs. Sanitize any raw HTML with DOMPurify and enforce a strict **Content Security Policy (CSP)** header.
2. **CSRF (Cross-Site Request Forgery)**: When authenticating via cookies, mark session cookies `HttpOnly; Secure; SameSite=Lax` (or `Strict`) and validate CSRF tokens on state-changing requests.
3. **Never Store Secrets in Client Bundles**: `NEXT_PUBLIC_*` variables are shipped in plaintext JavaScript—keep API keys strictly on the server.

## Recommended Sources

- [Google web.dev — Core Web Vitals](https://web.dev/explore/learn-core-web-vitals)
- [OWASP — Cross-Site Scripting (XSS) Prevention](https://cheatsheetseries.owasp.org/cheatsheets/Cross_Site_Scripting_Prevention_Cheat_Sheet.html)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('fullstack-rendering-with-spring-and-compose-html', 'Fullstack rendering with Spring and Compose HTML', 'In the last few months, I have been exploring a new way to render web pages in Spring applications with Compose HTML in collaboration with JetBrains, who recently shared their side', 'frontend', '["radar"]', NULL, 'published', '2026-12-08T15:14:27.402Z', '2026-12-08T15:14:27.402Z', 2, '[]', 0, NULL, NULL, 'en', NULL, 'https://spring.io/blog/2026/12/08/fullstack-rendering-with-spring-and-compose-html', 'Spring Engineering Blog', 1, '> [!NOTE]
> **Source:** [Spring Engineering Blog](https://spring.io/blog/2026/12/08/fullstack-rendering-with-spring-and-compose-html) · **Topic:** `Frontend` · **Published:** Dec 8, 2026 · **Author:** sdeleuze

## Overview

In the last few months, I have been exploring a new way to render web pages in Spring applications with Compose HTML in collaboration with JetBrains, who recently shared their side of the story in the Exploring Compose HTML for Server-Side Rendering blog post. Today, I am happy to share spring-compose-html , an experimental Spring integration for the Compose HTML Early Access Preview.

 It renders typed @Composable functions as HTML pages on the server side with Spring MVC (or Spring WebFlux), with optional client-side hydration with Kotlin/Wasm which is now stable or Kotlin/JS. Components are written in Kotlin, but the rest of your application can be written in Java, as shown below .

 The server renders the whole page (1), the browser displays it immediately (2), and only the interactive islands are hydrated (3).

 Why Compose HTML?

 One language from server to browser : the same type

## Key Metadata

- **Focus Area:** Frontend
- **Detected Tags:** `Frontend`
- **Origin Link:** [Read full article on Spring Engineering Blog](https://spring.io/blog/2026/12/08/fullstack-rendering-with-spring-and-compose-html)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('harness-adapters-for-all-now', 'Harness Adapters for All, Now!', 'Curated from Hugging Face Blog', 'ai', '["radar"]', NULL, 'published', '2026-12-08T03:07:30.689Z', '2026-12-08T03:07:30.689Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://huggingface.co/blog/harness-adapters-for-all', 'Hugging Face Blog', 1, '> [!NOTE]
> **Source:** [Hugging Face Blog](https://huggingface.co/blog/harness-adapters-for-all) · **Topic:** `AI` · **Published:** Dec 7, 2026

## Overview

Automatically curated engineering article from Hugging Face Blog matching your subscribed "AI" topic.

## Key Metadata

- **Focus Area:** AI
- **Detected Tags:** `AI`
- **Origin Link:** [Read full article on Hugging Face Blog](https://huggingface.co/blog/harness-adapters-for-all)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('has-an-ai-agent-ever-deleted-your-data-tell-us-what-happened', 'Has an AI Agent Ever Deleted Your Data? Tell Us What Happened', 'Hi friends! 👋 Raise your hand if an AI agent has ever done something to your data that made your...', 'database', '["radar","codenewbie","ai","beginners","database"]', NULL, 'published', '2026-12-04T18:14:37.509Z', '2026-12-04T18:14:37.509Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://dev.to/codenewbie/has-an-ai-agent-ever-deleted-your-data-tell-us-what-happened-4j9a', 'Dev.to · Database', 1, '> [!NOTE]
> **Source:** [Dev.to · Database](https://dev.to/codenewbie/has-an-ai-agent-ever-deleted-your-data-tell-us-what-happened-4j9a) · **Topic:** `Database` · **Published:** Dec 4, 2026 · **Author:** Lauren Lee👩🏼‍💻

## Overview

Hi friends! 👋 Raise your hand if an AI agent has ever done something to your data that made your...

## Key Metadata

- **Focus Area:** Database
- **Detected Tags:** `codenewbie`, `ai`, `beginners`, `database`
- **Origin Link:** [Read full article on Dev.to · Database](https://dev.to/codenewbie/has-an-ai-agent-ever-deleted-your-data-tell-us-what-happened-4j9a)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('how-bajaj-general-insurance-achieved-sub-second-log-search-with-amazon-opensearch-service', 'How Bajaj General Insurance achieved sub-second log search with Amazon OpenSearch Service', 'Bajaj General Insurance modernized its centralized observability platform with Amazon OpenSearch Service, moving off a 15 TB PostgreSQL backend. Learn how tiered storage, Amazon El', 'database', '["radar","amazon opensearch service","customer solutions"]', NULL, 'published', '2026-12-08T03:07:30.690Z', '2026-12-08T03:07:30.690Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://aws.amazon.com/blogs/architecture/how-bajaj-general-insurance-achieved-sub-second-log-search-with-amazon-opensearch-service/', 'AWS Architecture Blog', 1, '> [!NOTE]
> **Source:** [AWS Architecture Blog](https://aws.amazon.com/blogs/architecture/how-bajaj-general-insurance-achieved-sub-second-log-search-with-amazon-opensearch-service/) · **Topic:** `Database` · **Published:** Dec 7, 2026 · **Author:** Avinash Naik

## Overview

Bajaj General Insurance modernized its centralized observability platform with Amazon OpenSearch Service, moving off a 15 TB PostgreSQL backend. Learn how tiered storage, Amazon ElastiCache for Redis, and OpenSearch Dashboards cut log search from tens of seconds to milliseconds and gave every engineering team self-service access.

## Key Metadata

- **Focus Area:** Database
- **Detected Tags:** `amazon opensearch service`, `customer solutions`
- **Origin Link:** [Read full article on AWS Architecture Blog](https://aws.amazon.com/blogs/architecture/how-bajaj-general-insurance-achieved-sub-second-log-search-with-amazon-opensearch-service/)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('how-bee-implemented-zero-operator-access-for-personal-ai-on-aws', 'How Bee implemented Zero Operator Access for personal AI on AWS', 'Bee, an Amazon company, built a personal AI wearable with no mechanism for operators (Bee engineers, other Amazon employees, or AWS infrastructure operators) to access customer dat', 'infra', '["radar","customer solutions"]', NULL, 'published', '2026-12-04T08:37:55.747Z', '2026-12-04T08:37:55.747Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://aws.amazon.com/blogs/architecture/how-bee-implemented-zero-operator-access-for-personal-ai-on-aws/', 'AWS Architecture Blog', 1, '> [!NOTE]
> **Source:** [AWS Architecture Blog](https://aws.amazon.com/blogs/architecture/how-bee-implemented-zero-operator-access-for-personal-ai-on-aws/) · **Topic:** `Infra` · **Published:** Nov 21, 2026 · **Author:** Gopinath Jagadesan

## Overview

Bee, an Amazon company, built a personal AI wearable with no mechanism for operators (Bee engineers, other Amazon employees, or AWS infrastructure operators) to access customer data. Learn how Bee uses Amazon EC2 instance attestation and the AWS Nitro System to achieve Zero Operator Access (ZOA).

## Key Metadata

- **Focus Area:** Infra
- **Detected Tags:** `customer solutions`
- **Origin Link:** [Read full article on AWS Architecture Blog](https://aws.amazon.com/blogs/architecture/how-bee-implemented-zero-operator-access-for-personal-ai-on-aws/)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('how-i-built-zero-dependency-browser-solvers-for-all-6-wow-talebound-puzzles', 'How I Built Zero-Dependency Browser Solvers for All 6 WoW Talebound Puzzles', 'World of Warcraft''s Talebound mode introduced a handful of classic logic puzzles—Lights Out variants,...', 'algorithms', '["radar","gamedev","javascript","algorithms","webdev"]', NULL, 'published', '2026-12-07T02:05:43.170Z', '2026-12-07T02:05:43.170Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://dev.to/zack_building/how-i-built-zero-dependency-browser-solvers-for-all-6-wow-talebound-puzzles-4goi', 'Dev.to · Algorithms & DS', 1, '> [!NOTE]
> **Source:** [Dev.to · Algorithms & DS](https://dev.to/zack_building/how-i-built-zero-dependency-browser-solvers-for-all-6-wow-talebound-puzzles-4goi) · **Topic:** `Algorithms` · **Published:** Dec 3, 2026 · **Author:** Zack

## Overview

World of Warcraft''s Talebound mode introduced a handful of classic logic puzzles—Lights Out variants,...

## Key Metadata

- **Focus Area:** Algorithms
- **Detected Tags:** `gamedev`, `javascript`, `algorithms`, `webdev`
- **Origin Link:** [Read full article on Dev.to · Algorithms & DS](https://dev.to/zack_building/how-i-built-zero-dependency-browser-solvers-for-all-6-wow-talebound-puzzles-4goi)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('how-ibm-automated-iam-access-key-governance-at-enterprise-scale', 'How IBM automated IAM access key governance at enterprise scale', 'IBM''s Hyperscaler Center of Excellence built an automated IAM access key governance lifecycle that brought compliance from 49.3% to 100% across more than 200 AWS accounts in 26 day', 'infra', '["radar","advanced (300)","aws identity and access management (iam)","technical how-to"]', NULL, 'published', '2026-12-08T03:07:30.686Z', '2026-12-08T03:07:30.686Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://aws.amazon.com/blogs/architecture/how-ibm-automated-iam-access-key-governance-at-enterprise-scale/', 'AWS Architecture Blog', 1, '> [!NOTE]
> **Source:** [AWS Architecture Blog](https://aws.amazon.com/blogs/architecture/how-ibm-automated-iam-access-key-governance-at-enterprise-scale/) · **Topic:** `Infra` · **Published:** Dec 7, 2026 · **Author:** Frank Robinson

## Overview

IBM''s Hyperscaler Center of Excellence built an automated IAM access key governance lifecycle that brought compliance from 49.3% to 100% across more than 200 AWS accounts in 26 days, with over half of non-compliant keys rotated voluntarily before enforcement. Learn the four-pillar architecture and how to apply it in your own environment.

## Key Metadata

- **Focus Area:** Infra
- **Detected Tags:** `advanced (300)`, `aws identity and access management (iam)`, `technical how-to`
- **Origin Link:** [Read full article on AWS Architecture Blog](https://aws.amazon.com/blogs/architecture/how-ibm-automated-iam-access-key-governance-at-enterprise-scale/)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('how-netflix-turns-low-fidelity-media-into-production-grade-hdr-with-glownet', 'How Netflix Turns Low-Fidelity Media into Production-Grade HDR with GlowNet', 'Leo Isikdogan , Adam Davis, Francesco Luigi Giardiello, Benjamin Babcock, Carolyn Soo, Ananya Poddar, Nagendra Kamath, Patrick Hulce, Dao Mi, Pablo Delgado, Joseph McCormick, Paul', 'infra', '["radar","generative-ai","image-processing","machine-learning","computer-vision","media"]', NULL, 'published', '2026-12-04T08:37:55.745Z', '2026-12-04T08:37:55.745Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://netflixtechblog.com/how-netflix-turns-low-fidelity-media-into-production-grade-hdr-with-glownet-a13b8b1ae8da?source=rss----2615bd06b42e---4', 'Netflix TechBlog', 1, '> [!NOTE]
> **Source:** [Netflix TechBlog](https://netflixtechblog.com/how-netflix-turns-low-fidelity-media-into-production-grade-hdr-with-glownet-a13b8b1ae8da?source=rss----2615bd06b42e---4) · **Topic:** `Infra` · **Published:** Dec 1, 2026 · **Author:** Netflix Technology Blog

## Overview

Leo Isikdogan , Adam Davis, Francesco Luigi Giardiello, Benjamin Babcock, Carolyn Soo, Ananya Poddar, Nagendra Kamath, Patrick Hulce, Dao Mi, Pablo Delgado, Joseph McCormick, Paul Debevec

 Image quality is often reduced to one number: resolution. But in professional media production, more pixels barely scratch the surface. It’s only one dimension of improving an image. Each pixel also needs enough bit depth, dynamic range, and color information to survive compositing, color grading, and HDR finishing.

 GlowNet is an image and video enhancement model that helps us meet those real production needs. It takes compressed, low-fidelity, display-referred SDR media and reconstructs an uncompressed, high-fidelity, scene-referred representation. Using a single workflow, it cleans up compression artifacts, increases bit depth from 8-bit to 16-bit, expands dynamic range and color gamut, and upscal

## Key Metadata

- **Focus Area:** Infra
- **Detected Tags:** `generative-ai`, `image-processing`, `machine-learning`, `computer-vision`, `media`
- **Origin Link:** [Read full article on Netflix TechBlog](https://netflixtechblog.com/how-netflix-turns-low-fidelity-media-into-production-grade-hdr-with-glownet-a13b8b1ae8da?source=rss----2615bd06b42e---4)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('i-killed-a-sqlite-writer-mid-commit-to-see-what-would-survive', 'I killed a SQLite writer mid-commit to see what would survive', 'I killed and corrupted a WAL-mode SQLite database on purpose: an uncommitted transaction vanished cleanly, but chopping 200 bytes off an otherwise-good WAL file threw away a whole', 'database', '["radar","sqlite","database","performance","devops"]', NULL, 'published', '2026-12-04T08:37:57.092Z', '2026-12-04T08:37:57.092Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://dev.to/alexgeorgiev17/i-killed-a-sqlite-writer-mid-commit-to-see-what-would-survive-b38', 'Dev.to · Database', 1, '> [!NOTE]
> **Source:** [Dev.to · Database](https://dev.to/alexgeorgiev17/i-killed-a-sqlite-writer-mid-commit-to-see-what-would-survive-b38) · **Topic:** `Database` · **Published:** Nov 28, 2026 · **Author:** Alex Georgiev

## Overview

I killed and corrupted a WAL-mode SQLite database on purpose: an uncommitted transaction vanished cleanly, but chopping 200 bytes off an otherwise-good WAL file threw away a whole 50-row commit instead of just the damaged part.

## Key Metadata

- **Focus Area:** Database
- **Detected Tags:** `sqlite`, `database`, `performance`, `devops`
- **Origin Link:** [Read full article on Dev.to · Database](https://dev.to/alexgeorgiev17/i-killed-a-sqlite-writer-mid-commit-to-see-what-would-survive-b38)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('infra-part-1-kubernetes-architecture-control-plane-pods', 'Cloud & Kubernetes Infrastructure (Part 1): K8s Architecture, Control Plane & Pods', 'How Kubernetes reconciles desired state across API Server, etcd, Scheduler, Controller Manager, Kubelet, and the Pod lifecycle.', 'infra', '["kubernetes","infrastructure","etcd","pods"]', NULL, 'published', '2026-12-03T05:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Cloud & Kubernetes Infrastructure', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Kubernetes is a **declarative reconciliation loop**: you submit desired YAML state to the **API Server**, it persists in **etcd**, and controllers + **Kubelet** continuously drive worker nodes to match it.

## Control Plane vs Worker Nodes

- **API Server (`kube-apiserver`)**: The sole gatekeeper for all `kubectl` and internal reads/writes (auth, admission control, schema validation).
- **etcd**: Distributed Raft key-value store holding the cluster''s entire desired state.
- **Scheduler (`kube-scheduler`)**: Assigns newly created unbound Pods to suitable worker nodes based on CPU/RAM requests, node affinity, and taints/tolerations.
- **Controller Manager**: Runs reconciliation loops (`Deployment` -> `ReplicaSet` -> `Pod` counts).
- **Worker Node (`kubelet` + `containerd` + `kube-proxy`)**: `kubelet` runs Pods via CRI (`containerd`) and updates Pod status back to the API Server.

```mermaid
flowchart LR
    Kubectl["kubectl apply"] --> API["API Server"]
    API <--> Etcd[("etcd Raft Store")]
    API <--> Sched["Scheduler"]
    API <--> Ctrl["Controller Manager"]
    API <--> Kubelet["Worker Node: Kubelet + containerd"]
```

## Pod Lifecycle Essentials

A **Pod** is the smallest scheduling unit—wrapping one or more tightly coupled containers sharing one network IP (`localhost`) and mounted volumes. Treat Pods as **ephemeral**; rely on `Deployment` (stateless apps) or `StatefulSet` (ordered identities + stable PVCs like Kafka/DBs).

## Key Takeaways

- Never edit live cluster objects imperatively in production—commit manifests to Git.
- Separate workloads across dedicated node pools using **taints and tolerations** (e.g., isolate GPU/ML pods or StatefulSets from bursty stateless APIs).

## Recommended Sources

- [Kubernetes Official Docs — Cluster Architecture](https://kubernetes.io/docs/concepts/architecture/)
- [Kubernetes Official Docs — Pod Lifecycle](https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('infra-part-2-kubernetes-scaling-probes-ha', 'Cloud & Kubernetes Infrastructure (Part 2): Probes, Resource Limits, PDBs & Autoscaling', 'Hardening Kubernetes workloads for production traffic using Startup/Readiness/Liveness probes, CPU/Memory requests vs limits, PDBs, and HPA.', 'infra', '["kubernetes","autoscaling","reliability","probes"]', NULL, 'published', '2026-12-03T05:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Cloud & Kubernetes Infrastructure', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Set accurate `readinessProbe` vs `livenessProbe`, distinguish `requests` (scheduling floor) from `limits` (OOM/CPU ceiling), and add **PodDisruptionBudgets (PDB)** so node upgrades never take down all replicas.

## Probes: Stop Killing Healthy Slow-Starting Pods

| Probe Type | Action on Failure | What It Should Check |
| :--- | :--- | :--- |
| **`startupProbe`** | Kills container if slow startup exceeds threshold | Protects slow-booting Spring Boot apps before liveness runs |
| **`readinessProbe`** | Removes Pod IP from Service `EndpointSlice` (no traffic) | App ready + essential local warmups (avoid failing on flaky external APIs!) |
| **`livenessProbe`** | Restarts container (`CrashLoopBackOff` risk!) | Deadlock / corrupted process only—never check external DB health here! |

```mermaid
flowchart LR
    Start["Container Start"] --> Startup{"startupProbe OK?"}
    Startup -- Yes --> Ready{"readinessProbe OK?"}
    Ready -- Yes --> Traffic["Receive Service Traffic"]
    Ready -- No --> Remove["Remove from Service Endpoints"]
    Startup -- Live Check Fails --> Restart["Kubelet Restarts Pod"]
```

## Production Deployment Spec Snippet

```yaml
resources:
  requests:
    cpu: "250m"
    memory: "512Mi"
  limits:
    memory: "512Mi" # Set memory request == limit for Guaranteed RAM, avoid CPU throttling traps
readinessProbe:
  httpGet:
    path: /actuator/health/readiness
    port: 8080
  periodSeconds: 5
livenessProbe:
  httpGet:
    path: /actuator/health/liveness
    port: 8080
  periodSeconds: 10
```

## Scaling & Voluntary Eviction Safety

- **HPA (HorizontalPodAutoscaler)** scales replica count based on CPU/memory or custom Prometheus metrics; **KEDA** adds event-driven scaling on Kafka consumer lag or RabbitMQ queue depth.
- **PDB (`minAvailable: 2` or `maxUnavailable: 1`)** guarantees node drains never evict all healthy replicas simultaneously.

## Recommended Sources

- [Kubernetes Docs — Configure Liveness, Readiness & Startup Probes](https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/)
- [Kubernetes Docs — Pod Disruption Budgets](https://kubernetes.io/docs/concepts/workloads/pods/disruptions/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('infra-part-3-terraform-iac-state-modules-drift', 'Cloud & Kubernetes Infrastructure (Part 3): Terraform IaC, State Locking, Modules & Drift', 'Managing cloud infrastructure safely as versioned code using Terraform DAG planning, encrypted remote state locking, reusable modules, and drift checks.', 'infra', '["terraform","iac","cloud","devops"]', NULL, 'published', '2026-12-03T05:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Cloud & Kubernetes Infrastructure', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** **Terraform** turns cloud infrastructure into reviewable pull requests: always store `.tfstate` remotely with encryption and locking, split state by blast radius, and review `terraform plan` before every apply.

## Declarative Dependency Graph & Remote State

Terraform compares your `.tf` HCL files against the recorded **state file** and live cloud APIs to build a Directed Acyclic Graph (DAG) execution plan (`terraform plan`).

```mermaid
flowchart LR
    HCL["Terraform Modules (.tf)"] --> Plan["terraform plan (Diff vs State + Cloud)"]
    Plan --> PR["PR Review & Approval"]
    PR --> Apply["terraform apply (Acquire Remote State Lock)"]
    Apply --> Cloud["Provision VPC / EKS / RDS"]
    Apply --> State[("Encrypted S3 / GCS State + Lock")]
```

## Production State & Module Rules

1. **Never commit `terraform.tfstate` to Git**: State contains resource IDs and sometimes sensitive attributes—store it in S3 (`use_lockfile = true` or DynamoDB lock), GCS, or Terraform Cloud with versioning and KMS encryption enabled.
2. **Isolate Blast Radius**: Split networking (`vpc/`), stateful databases (`rds/`), and Kubernetes clusters (`eks/`) into separate state workspaces so a routine cluster tweak never risks destroying a database.
3. **Reusable Versioned Modules**: Pin module versions (`?ref=v1.4.0`) and provider constraints (`required_version`, `~> 5.0`) so builds remain deterministic months later.

```hcl
terraform {
  required_version = ">= 1.9"
  backend "s3" {
    bucket       = "folio-tf-state-prod"
    key          = "infra/eks/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
```

## Handling Configuration Drift

Manual edits inside the AWS/GCP console create **drift**. Schedule periodic `terraform plan -detailed-exitcode` CI checks to alert teams when live infrastructure diverges from Git.

## Recommended Sources

- [HashiCorp Terraform Docs — State & Locking](https://developer.hashicorp.com/terraform/language/state)
- [Google Cloud — Best Practices for Using Terraform](https://cloud.google.com/docs/terraform/best-practices-for-terraform)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('infra-part-4-cloud-security-vpc-iam-secrets-dr', 'Cloud & Kubernetes Infrastructure (Part 4): Cloud Security, VPCs, IAM, Secrets & DR', 'Defense-in-depth for cloud infrastructure: VPC public/private subnet segmentation, least-privilege IAM, Vault/KMS secret rotation, and RPO/RTO planning.', 'infra', '["cloud-security","vpc","iam","disaster-recovery"]', NULL, 'published', '2026-12-03T05:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Cloud & Kubernetes Infrastructure', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Place databases and compute pods inside **private subnets**, eliminate static long-lived API keys via workload IAM identity (IRSA / Workload Identity), and test backups against concrete **RPO** and **RTO** targets.

## Network Segmentation & Least-Privilege Identity

- **VPC Subnet Tiering**: Only Edge Load Balancers and NAT Gateways sit in **public subnets**. Application Kubernetes nodes sit in **private subnets**, and managed databases sit in **isolated subnets** with zero direct internet ingress.
- **Workload Identity over Static Keys**: On EKS/GKE, bind Kubernetes `ServiceAccount` tokens directly to scoped cloud IAM roles (AWS IRSA / GCP Workload Identity Federation) instead of storing `AWS_SECRET_ACCESS_KEY` inside `.env` files.
- **Secrets Management**: Store credentials in AWS Secrets Manager / GCP Secret Manager / HashiCorp Vault and sync into pods via External Secrets Operator or CSI drivers—never commit secrets to Git.

```mermaid
flowchart LR
    Internet["Internet"] --> Pub["Public Subnet: ALB / NAT Gateway"]
    Pub --> Priv["Private Subnet: App Pods (IAM Role)"]
    Priv --> Iso["Isolated Subnet: PostgreSQL / Redis (KMS Encrypted)"]
```

## Disaster Recovery: RPO vs RTO

| Metric | Question Answered | Typical Pattern |
| :--- | :--- | :--- |
| **RPO (Recovery Point Objective)** | How much recent data can we afford to lose? | Sync Multi-AZ replication (`RPO ~ 0`), cross-region async WAL + snapshots (`RPO < 5m`) |
| **RTO (Recovery Time Objective)** | How fast must service restore after a region fails? | Active-Passive warm standby vs Active-Active multi-region DNS failover |

## Key Pitfalls & Takeaways

- **Untested backups are not backups**: Automate periodic restore drills into an isolated staging VPC to verify real RTO and schema integrity.

## Recommended Sources

- [AWS Well-Architected — Security Pillar](https://docs.aws.amazon.com/wellarchitected/latest/security-pillar/welcome.html)
- [Google Cloud Architecture Framework — Reliability & DR](https://cloud.google.com/architecture/framework/reliability)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('introducing-spring-ai-agent-type-safe-agentic-foundations-for-java-and-kotlin', 'Introducing Spring AI Agent: Type-Safe Agentic Foundations for Java and Kotlin', 'On behalf of the Spring AI team, I''m excited to introduce Spring AI Agent, a new project that brings type-safe agentic foundations to Java and Kotlin.

 An agent is a model plus a', 'java', '["radar"]', NULL, 'published', '2026-12-04T08:39:41.095Z', '2026-12-04T08:39:41.095Z', 2, '[]', 0, NULL, NULL, 'en', NULL, 'https://spring.io/blog/2026/12/03/spring-ai-agent-announcement', 'Spring Engineering Blog', 1, '> [!NOTE]
> **Source:** [Spring Engineering Blog](https://spring.io/blog/2026/12/03/spring-ai-agent-announcement) · **Topic:** `Java` · **Published:** Dec 3, 2026 · **Author:** sdeleuze

## Overview

On behalf of the Spring AI team, I''m excited to introduce Spring AI Agent, a new project that brings type-safe agentic foundations to Java and Kotlin.

 An agent is a model plus a harness, and Spring AI already lets you build one with ChatClient . The recently released Spring AI 2.1 added session memory with compaction, tool call confirmation, and reasoning that survives round trips to the model.

 Spring AI Agent is a set of modules built on Spring AI 2.1 that adds:

 foundations designed for any kind of agent,

 a new way to build and orchestrate agents with type-safe graphs,

 enterprise-grade agentic features such as durability,

 interoperability with A2A protocol support.

 Spring AI Agent is incubating in spring-projects-experimental/spring-ai-agent for the next few months so that we can gather your feedback. We then plan to merge it into Spring AI as part of Spring AI 3.0 to be r

## Key Metadata

- **Focus Area:** Java
- **Detected Tags:** `Java`
- **Origin Link:** [Read full article on Spring Engineering Blog](https://spring.io/blog/2026/12/03/spring-ai-agent-announcement)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('java-part-1-collections-generics-records-streams', 'Java & Spring Boot Mastery (Part 1): Collections Internals, Records, Sealed Types & Streams', 'How HashMap treeification, ArrayList growth, and ConcurrentHashMap work under the hood, plus modern Java 17/21 Records, Sealed classes, and Streams.', 'java', '["java","collections","hashmap","records","streams"]', NULL, 'published', '2026-12-03T08:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Java & Spring Boot Mastery', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Know your Java collection internals (`HashMap` bins -> red-black trees at 8, `ConcurrentHashMap` CAS + bin locks), model immutable data with `record` + `sealed interface`, and avoid Streams when tight loops or checked exceptions hurt clarity.

## Collection Internals Every Senior Java Dev Knows

| Class | Backing Structure | Key Growth / Concurrency Mechanism | Pitfall |
| :--- | :--- | :--- | :--- |
| **`ArrayList`** | Contiguous `Object[]` | Grows `1.5x` (`old + (old >> 1)`) | Pre-size `new ArrayList<>(n)` when size known |
| **`HashMap`** | Bucket array + linked list / tree | Resizes `2x` at `0.75` load; **treeifies bin to Red-Black Tree at >= 8** | Mutable keys breaking `equals`/`hashCode` lose entries! |
| **`ConcurrentHashMap`** | CAS + `synchronized` per bucket head | Lock-free reads (`volatile`); fine-grained bin locks on writes | Never allows `null` keys or values |
| **`ArrayDeque`** | Circular `Object[]` | Doubles capacity (`2x`) | Faster than `LinkedList` for both stacks and queues |

```mermaid
flowchart LR
    Put["map.put(k, v)"] --> Hash["Hash & Bucket Index"]
    Hash --> Bin{"Bucket Chain Length >= 8?"}
    Bin -- "No" --> List["Append Linked Node O(1) avg"]
    Bin -- "Yes (Table >= 64)" --> Tree["Treeify to Red-Black Tree O(log n) worst"]
```

## Modern Java 17/21 Algebraic Data Types (`record` + `sealed`)

Pair `sealed interface` with `record` and Java 21 pattern-matching `switch` for compiler-verified exhaustive domain modeling:

```java
public sealed interface PaymentResult permits PaymentResult.Approved, PaymentResult.Declined {
    record Approved(String authCode, long capturedCents) implements PaymentResult {}
    record Declined(String reasonCode, boolean retryable) implements PaymentResult {}
}

public String summarize(PaymentResult result) {
    return switch (result) {
        case PaymentResult.Approved a -> "Captured " + a.capturedCents() + " (" + a.authCode() + ")";
        case PaymentResult.Declined d -> d.retryable() ? "Retry: " + d.reasonCode() : "Failed: " + d.reasonCode();
    };
}
```

## Recommended Sources

- [Baeldung — Java HashMap & Collections Internals](https://www.baeldung.com/java-hashmap)
- [OpenJDK JEPs — Records & Sealed Classes](https://openjdk.org/projects/jdk/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('java-part-2-jvm-classloading-memory-gc', 'Java & Spring Boot Mastery (Part 2): JVM Classloading, Memory Model & GC Tuning', 'How JVM Classloaders, Heap generations, TLABs, Metaspace, and Escape Analysis work—plus choosing between G1GC and Generational ZGC.', 'java', '["jvm","garbage-collection","zgc","g1gc","java"]', NULL, 'published', '2026-12-03T08:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Java & Spring Boot Mastery', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** The JVM allocates fast via thread-local TLABs and JIT escape analysis, splits memory into Heap (`-Xmx`) and native Metaspace/Stacks, and gives you G1GC (balanced throughput) or Generational ZGC (sub-millisecond pauses).

## Classloading & JVM Memory Regions

1. **Classloading**: Bootstrap -> Platform -> Application classloaders load bytecode using **parent delegation** (`load` -> `link` -> `initialize`).
2. **Heap (`-Xmx`)**: Holds objects across Young Gen (Eden + Survivor spaces) and Old Gen. Each thread gets a private **TLAB** (Thread-Local Allocation Buffer) for lock-free pointer-bump allocation.
3. **Non-Heap Native Memory**: **Metaspace** (class metadata—watch leaks from dynamic proxy generation!), JIT Code Cache, Thread Stacks (`~1MB` per platform thread), and Direct `ByteBuffer`s (Netty/NIO).

```mermaid
flowchart LR
    Alloc["new OrderDTO()"] --> Escape{"JIT Escape Analysis?"}
    Escape -- "Does not escape method" --> Stack["Scalar Replacement / Stack Alloc (Zero GC!)"]
    Escape -- "Escapes method" --> TLAB["Fast Bump-Pointer in Thread TLAB (Eden)"]
```

## G1GC vs Generational ZGC (Java 21+)

| Dimension | G1GC (Default) | Generational ZGC (`-XX:+UseZGC -XX:+ZGenerational`) |
| :--- | :--- | :--- |
| **Pause Times** | Typically 50–200ms STW evacuation pauses | Sub-millisecond (`< 1ms`) concurrent relocation |
| **Throughput / CPU** | Higher peak throughput, lower CPU overhead | Slightly higher CPU overhead for colored pointers/barriers |
| **Container Flag** | `-XX:MaxRAMPercentage=75.0` | `-XX:MaxRAMPercentage=75.0 -XX:+UseZGC -XX:+ZGenerational` |

> [!TIP]
> For a deeper dive into container sizing and GC logging flags, see [Java Backend Engineering Handbook](/books/java-backend-handbook).

## Recommended Sources

- [Oracle HotSpot VM Garbage Collection Tuning Guide](https://docs.oracle.com/en/java/javase/21/gctuning/)
- [Baeldung — JVM Memory & Garbage Collectors](https://www.baeldung.com/jvm-garbage-collectors)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('java-part-3-concurrency-jmm-locks-completablefuture-virtual-threads', 'Java & Spring Boot Mastery (Part 3): Concurrency, JMM, CompletableFuture & Virtual Threads', 'Mastering the Java Memory Model (volatile, happens-before), ReentrantLock vs synchronized, CompletableFuture fan-out, and Java 21 Virtual Threads.', 'java', '["java-concurrency","virtual-threads","jmm","completablefuture"]', NULL, 'published', '2026-12-03T08:20:00.000Z', '2026-12-04T13:30:00.000Z', 1, '["Diagram","Code"]', 0, 'Java & Spring Boot Mastery', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Understand `happens-before` visibility (`volatile` is not atomic `count++`!), prefer `CompletableFuture` timeouts or Java 21 Virtual Threads for I/O concurrency, and swap `synchronized` around I/O for `ReentrantLock`.

## Java Memory Model (JMM) in 3 Rules

1. **Visibility vs Atomicity**: `volatile` guarantees cross-thread memory visibility and prevents instruction reordering via a **happens-before** edge, but `volatile int count; count++;` is still a non-atomic read-modify-write race—use `AtomicInteger` or `LongAdder` instead!
2. **Thread Pools**: Always bound `ThreadPoolExecutor` queues and thread counts—never use unbounded `Executors.newCachedThreadPool()` or `newFixedThreadPool()` blindly under spikes.
3. **Virtual Threads (Java 21+)**: Lightweight heap-mounted continuations (`spring.threads.virtual.enabled=true`). Never pool virtual threads; use semaphores for downstream concurrency limits (see [Java Virtual Threads Deep Dive](/posts/java-virtual-threads-deep-dive)).

```mermaid
flowchart LR
    Task["Concurrent I/O Work"] --> FanOut["CompletableFuture.allOf(...) + orTimeout"]
    Task --> Loom["Executors.newVirtualThreadPerTaskExecutor()"]
    Loom --> Lock["Guard Blocking I/O with ReentrantLock (Avoid Pinning in JDK 21)"]
```

## Practical Pattern: Bounded Parallel Fan-Out with `CompletableFuture`

```java
public DashboardView loadDashboard(UUID userId, Executor ioExecutor) {
    CompletableFuture<Profile> profileFut = CompletableFuture
            .supplyAsync(() -> profileClient.fetch(userId), ioExecutor)
            .orTimeout(2, TimeUnit.SECONDS);

    CompletableFuture<List<Order>> ordersFut = CompletableFuture
            .supplyAsync(() -> orderClient.recent(userId), ioExecutor)
            .orTimeout(2, TimeUnit.SECONDS)
            .exceptionally(ex -> List.of()); // graceful degradation on non-critical slice

    return profileFut.thenCombine(ordersFut, DashboardView::new).join();
}
```

## Recommended Sources

- [Baeldung — Java Concurrency & CompletableFuture](https://www.baeldung.com/java-completablefuture)
- [OpenJDK JEP 444 — Virtual Threads](https://openjdk.org/jeps/444)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('java-part-4-spring-boot-ioc-aop-jpa-production', 'Java & Spring Boot Mastery (Part 4): IoC, AOP Proxies, JPA N+1 & Production Setup', 'How Spring IoC & AOP dynamic proxies break on self-invocation, eliminating Hibernate N+1 queries, Flyway migrations, and Micrometer observability.', 'java', '["spring-boot","spring-data-jpa","hibernate","flyway","java"]', NULL, 'published', '2026-12-03T08:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Java & Spring Boot Mastery', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Spring wraps beans in **AOP proxies** so `@Transactional` and `@Cacheable` silently fail on `this.method()` self-invocation. Keep `open-in-view: false`, fetch associations explicitly to kill N+1 queries, and manage schemas via Flyway.

## Spring IoC & Proxy Traps

Spring constructs beans through the `ApplicationContext`, injects dependencies (prefer **constructor injection** for immutability and easy unit testing), and wraps annotated beans in **CGLIB / JDK Dynamic Proxies**.

```mermaid
flowchart LR
    Caller["Controller"] -->|Calls Proxy| Proxy["Spring AOP Proxy (@Transactional)"]
    Proxy -->|Opens TX + Calls Target| Target["OrderService.placeOrder()"]
    Target -.->|"this.helper() bypasses proxy! (@Transactional ignored)"| Helper["Self-Invocation Trap"]
```

- **Self-Invocation Bug**: Calling `this.saveChild()` inside the same bean bypasses the AOP proxy—`@Transactional(propagation = REQUIRES_NEW)` or `@Async` does **not** run! Extract the inner method into a separate Spring bean.

## Killing Hibernate / JPA N+1 Queries

Loading 50 orders (`1` query) and iterating `order.getItems()` lazily fires `50` additional SQL queries!
1. Set `spring.jpa.open-in-view=false` so lazy loading outside transactions fails fast in tests rather than leaking DB connections during JSON serialization.
2. Fetch required associations explicitly with `@EntityGraph` or `JOIN FETCH`:

```java
public interface OrderRepository extends JpaRepository<OrderEntity, UUID> {

    @EntityGraph(attributePaths = {"items"})
    @Query("SELECT o FROM OrderEntity o WHERE o.customerId = :customerId")
    List<OrderEntity> findWithItemsByCustomerId(@Param("customerId") UUID customerId);
}
```

## Production Spring Boot Checklist

- **Migrations**: Disable `hibernate.ddl-auto=update` in production; set `validate` and manage every table/index change with **Flyway** (`V1__init.sql`, `V2__add_outbox.sql`).
- **Actuator & Micrometer**: Expose `/actuator/health/readiness`, `/actuator/health/liveness`, and `/actuator/prometheus` on a separate management port or restricted internal network.

## Recommended Sources

- [Spring Boot Official Reference Documentation](https://docs.spring.io/spring-boot/reference/index.html)
- [Baeldung — Spring Transaction & Hibernate N+1 Guide](https://www.baeldung.com/spring-hibernate-n1-problem)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('java-virtual-threads-deep-dive', 'Java Virtual Threads (Project Loom) Deep Dive: Carrier Threads, Pinning & Throughput', 'Understanding how JVM virtual threads decouple concurrency from OS threads, when pinning occurs on synchronized blocks, and how to benchmark I/O-heavy microservices.', 'java', '["java","jvm","concurrency","virtual-threads"]', NULL, 'published', '2026-11-24T14:20:00.000Z', '2026-11-29T08:15:00.000Z', 3, '["Diagram","Code"]', 1, NULL, NULL, 'en', NULL, NULL, NULL, 0, 'For two decades, scaling blocking Java services meant tuning platform thread pools (`200` Tomcat threads) or rewriting straightforward imperative code into reactive `Mono`/`Flux` chains. Virtual threads introduced in Java 21 bring lightweight `M:N` user-mode scheduling directly into the JVM.

## How Virtual Threads Schedule onto Carrier Threads

Every platform thread wraps a `1:1` OS kernel thread with ~1 MB of native stack memory. Virtual threads live as lightweight continuation objects on the Java heap and mount onto a `ForkJoinPool` of carrier threads only while actively computing.

```mermaid
flowchart LR
    subgraph Virtual["Thousands of Virtual Threads (Heap Continuations)"]
        VT1[Virtual Thread #1]
        VT2[Virtual Thread #2]
        VT3[Virtual Thread #3]
    end
    subgraph Carriers["OS Carrier Pool (CPU Cores)"]
        C1[Carrier Thread 1]
        C2[Carrier Thread 2]
    end
    VT1 -- "Mounted (CPU work)" --> C1
    VT2 -- "Unmounted on Blocking I/O" -.-> Park[(Heap Continuation Stack)]
    VT3 -- "Mounted while VT2 waits" --> C2
```

When a virtual thread calls a blocking socket read or `Thread.sleep()`, the JVM parks its stack chunk on the heap and immediately frees the carrier thread to run another virtual thread.

## Thread-Per-Task Simplicity in Modern Java

```java
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.util.concurrent.Executors;

public class VirtualThreadFanOut {
    private static final HttpClient CLIENT = HttpClient.newHttpClient();

    public static void main(String[] args) throws Exception {
        try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
            for (int i = 0; i < 10_000; i++) {
                int id = i;
                executor.submit(() -> fetchOrder(id));
            }
        }
    }

    private static String fetchOrder(int id) throws Exception {
        var req = HttpRequest.newBuilder(URI.create("https://httpbin.org/anything/" + id)).build();
        return CLIENT.send(req, HttpResponse.BodyHandlers.ofString()).body();
    }
}
```

## Platform vs Virtual Threads Comparison

| Dimension | Platform Threads | Virtual Threads |
| :--- | :--- | :--- |
| Memory per thread | ~1 MB native stack | ~few KB heap stack chunk |
| Practical concurrency | Hundreds to low thousands | Hundreds of thousands |
| Scheduling | OS kernel preemptive | JVM `ForkJoinPool` cooperative unmount |
| Best workload | CPU-bound heavy math | High-concurrency network / DB I/O |
| Pooling pattern | Mandatory (`ExecutorService` pool) | **Never pool** — create one per task |

## Watch Out for Pinning (`synchronized` + I/O)

> [!CAUTION]
> In Java 21–23, holding a `synchronized` monitor lock while performing blocking I/O pins the virtual thread to its OS carrier thread. Replace hot-path `synchronized` blocks that guard network or JDBC calls with `ReentrantLock` (note: Java 24 JEP 491 resolves monitor pinning directly in the JVM).

```java
private final ReentrantLock lock = new ReentrantLock();

public String fetchWithLock() {
    lock.lock();
    try {
        return remoteClient.callBlockingApi();
    } finally {
        lock.unlock();
    }
}
```

> [!NOTE]
> Enable `-Djdk.tracePinnedThreads=full` or monitor `jdk.VirtualThreadPinned` JFR events in staging to catch accidental pinning before production rollout.
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('kubernetes-networking-cni-explained', 'Kubernetes Networking & CNI Explained: Pod-to-Pod Packet Flow', 'Tracing how a packet travels from a Pod''s veth pair across Linux network namespaces, bridge/eBPF dataplanes, and kube-proxy NAT rules to reach another node.', 'network', '["kubernetes","networking","linux","ebpf"]', NULL, 'published', '2026-11-20T11:10:00.000Z', '2026-11-22T15:00:00.000Z', 2, '["Diagram","Code"]', 0, NULL, NULL, 'en', NULL, NULL, NULL, 0, 'Every Kubernetes cluster promises a flat network model: every Pod gets a unique IP address, and Pods can communicate directly without NAT. Understanding how Linux network namespaces and Container Network Interface (CNI) plugins uphold that contract makes debugging production packet drops dramatically faster.

## End-to-End Cross-Node Pod Packet Flow

```mermaid
flowchart LR
    subgraph NodeA["Worker Node A (10.0.1.10)"]
        Pod1["Pod A (10.244.1.5)<br/>eth0"] -->|veth pair| HostA["Root Netns<br/>vethA / cni0 / eBPF"]
        HostA -->|Overlay VXLAN or BGP| NIC_A[eth0]
    end
    NIC_A -->|Cluster VPC Network| NIC_B[eth0]
    subgraph NodeB["Worker Node B (10.0.2.15)"]
        NIC_B -->|Decapsulate| HostB["Root Netns<br/>vethB / eBPF"]
        HostB -->|veth pair| Pod2["Pod B (10.244.2.8)<br/>eth0"]
    end
```

## Inspecting Pod Interfaces from the Node

When a container starts, the kubelet invokes the CNI binary (`calico`, `cilium`, `flannel`, or `aws-vpc-cni`), which creates a virtual Ethernet (`veth`) cable: one end sits inside the Pod''s isolated network namespace as `eth0`, and the other end stays in the host root namespace.

```bash
# Find the pod''s peer interface index inside the container
kubectl exec -it api-pod -- ip link show eth0

# Inspect host-side veth pairs & routing table on the worker node
ip route get 10.244.2.8
tcpdump -i any -nn host 10.244.2.8 and port 8080
```

## Service ClusterIP Translation: iptables vs eBPF

When Pod A sends traffic to a Kubernetes `Service` ClusterIP (`10.96.45.12`), that IP does not exist on any physical NIC. Instead, either `kube-proxy` (via `iptables`/`ipvs`) or an eBPF hook (`Cilium`) intercepts `connect()` / socket packets and rewrites the destination to one of the healthy backing `EndpointSlice` IPs.

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-api-to-postgres
  namespace: production
spec:
  podSelector:
    matchLabels:
      app: postgres
  policyTypes:
    - Ingress
  ingress:
    - from:
        - podSelector:
            matchLabels:
              app: api-gateway
      ports:
        - protocol: TCP
          port: 5432
```

> [!WARNING]
> Standard `kube-proxy` iptables mode evaluates rules sequentially ($O(N)$ per service). On clusters with thousands of services, switching to IPVS or Cilium eBPF hash lookups cuts tail connection latency significantly.
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('kubernetes-v138-sneak-peek', 'Kubernetes v1.38 Sneak Peek', 'As we get closer to the release date for Kubernetes v1.38, the project develops and matures,
features may be deprecated, removed, or replaced with better ones for the project''s ove', 'devops', '["radar"]', NULL, 'published', '2026-12-04T09:32:23.185Z', '2026-12-04T09:32:23.185Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://kubernetes.io/blog/2026/11/23/kubernetes-v1-38-sneak-peek/', 'Kubernetes Blog', 1, '> [!NOTE]
> **Source:** [Kubernetes Blog](https://kubernetes.io/blog/2026/11/23/kubernetes-v1-38-sneak-peek/) · **Topic:** `DevOps` · **Published:** Nov 23, 2026

## Overview

As we get closer to the release date for Kubernetes v1.38, the project develops and matures,
features may be deprecated, removed, or replaced with better ones for the project''s overall health.
This blog post outlines some of the planned changes for the Kubernetes v1.38 release that the
release team feels you should be aware of for the continued maintenance of your Kubernetes
environment and keeping up to date with the latest changes. The information listed below is based
on the current status of the v1.38 release and may change before the actual release date.

 Deprecations and removals for Kubernetes v1.38

 kubectl: WebSocket opt-out environment variables removed

 kubectl has used WebSockets instead of SPDY by default for kubectl exec , attach and cp since
v1.30, and for kubectl port-forward since v1.31. The KUBECTL_REMOTE_COMMAND_WEBSOCKETS and
 KUBECTL_PORT_FORWARD_WEBSOCKETS enviro

## Key Metadata

- **Focus Area:** DevOps
- **Detected Tags:** `DevOps`
- **Origin Link:** [Read full article on Kubernetes Blog](https://kubernetes.io/blog/2026/11/23/kubernetes-v1-38-sneak-peek/)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('kueue-now-works-with-karpenter-capacity-aware-admission-with-capacitybuffers', 'Kueue Now Works with Karpenter: Capacity-Aware Admission with CapacityBuffers', 'Many teams run batch and AI/ML workloads on clusters that grow and shrink with demand.
 Kueue decides when those workloads can start,
and an autoscaler such as Karpenter adds the n', 'backend', '["radar"]', NULL, 'published', '2026-12-09T05:09:50.604Z', '2026-12-09T05:09:50.604Z', 2, '[]', 0, NULL, NULL, 'en', NULL, 'https://kubernetes.io/blog/2026/12/08/kueue-karpenter-capacitybuffers/', 'Kubernetes Blog', 1, '> [!NOTE]
> **Source:** [Kubernetes Blog](https://kubernetes.io/blog/2026/12/08/kueue-karpenter-capacitybuffers/) · **Topic:** `Backend` · **Published:** Dec 9, 2026

## Overview

Many teams run batch and AI/ML workloads on clusters that grow and shrink with demand.
 Kueue decides when those workloads can start,
and an autoscaler such as Karpenter adds the nodes they need.
Until now, Kueue could admit a job before Karpenter had the nodes for it, because Kueue had no way to ask Karpenter for capacity and wait until it was ready.

 Kueue v0.21 adds a CapacityBuffer admission check , an alpha feature that closes this gap.
Kueue now asks the autoscaler for capacity through the
 CapacityBuffer API,
which Karpenter supports, and admits a workload only after Karpenter reports that it has room for it.

 Quota is not capacity

 Kueue admits a workload when its ClusterQueue has enough quota for it.
Quota is a budget: it says how much CPU, GPUs, or other resources a team may use, not how many nodes exist right now.
On a cluster that scales with demand, the nodes for that quo

## Key Metadata

- **Focus Area:** Backend
- **Detected Tags:** `Backend`
- **Origin Link:** [Read full article on Kubernetes Blog](https://kubernetes.io/blog/2026/12/08/kueue-karpenter-capacitybuffers/)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('making-sites-using-cloudflare-easier-to-find', 'Making sites using Cloudflare easier to find', 'Our pilot helped discover hundreds of millions of new pages using just 1% of our network. Now we''re bringing the same benefit to every site using Cloudflare.', 'network', '["radar","ai","ai search","bots","crawlers","discovery"]', NULL, 'published', '2026-12-08T22:29:41.474Z', '2026-12-08T22:29:41.474Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://blog.cloudflare.com/ai-discovery/', 'Cloudflare Blog', 1, '> [!NOTE]
> **Source:** [Cloudflare Blog](https://blog.cloudflare.com/ai-discovery/) · **Topic:** `Network` · **Published:** Dec 9, 2026 · **Author:** Matthew Conroy

## Overview

Our pilot helped discover hundreds of millions of new pages using just 1% of our network. Now we''re bringing the same benefit to every site using Cloudflare.

## Key Metadata

- **Focus Area:** Network
- **Detected Tags:** `ai`, `ai search`, `bots`, `crawlers`, `discovery`
- **Origin Link:** [Read full article on Cloudflare Blog](https://blog.cloudflare.com/ai-discovery/)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('managed-secrets-with-spring-vault-revisited', 'Managed Secrets with Spring Vault revisited', 'Managing Secrets with Vault was our first blog post on how Vault helps to manage secrets at scale. Here we are again, 10 years later. This blog post is first of two parts on manage', 'database', '["radar"]', NULL, 'published', '2026-12-04T18:14:37.502Z', '2026-12-04T18:14:37.502Z', 2, '[]', 0, NULL, NULL, 'en', NULL, 'https://spring.io/blog/2026/12/04/vault-managed-secrets-revisited', 'Spring Engineering Blog', 1, '> [!NOTE]
> **Source:** [Spring Engineering Blog](https://spring.io/blog/2026/12/04/vault-managed-secrets-revisited) · **Topic:** `Database` · **Published:** Dec 4, 2026 · **Author:** mp911de

## Overview

Managing Secrets with Vault was our first blog post on how Vault helps to manage secrets at scale. Here we are again, 10 years later. This blog post is first of two parts on managed secrets and managed certificates, a topic that looked rather innocent when we started writing. This part covers credentials in motion and a refined arrangement for declaring and consuming secrets in your application.

 Managing secrets

 Vault started as storage for credentials in a Key-Value store. It evolved quickly towards a suite of integrations across various databases and services yet the core idea remained stable: A place for secrets that humans or machines can manage.

 Spring Vault''s support for lease renewal and secret rotation is a key component to keep leases alive as long as your application remains alive. Upon application shutdown leases are revoked or, in the case the application shuts down uni

## Key Metadata

- **Focus Area:** Database
- **Detected Tags:** `Database`
- **Origin Link:** [Read full article on Spring Engineering Blog](https://spring.io/blog/2026/12/04/vault-managed-secrets-revisited)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('molmo-3-bringing-3d-understanding-and-grounding-to-an-open-vision-language-model', 'Molmo 3: Bringing 3D understanding and grounding to an open vision-language model', 'Curated from Hugging Face Blog', 'ai', '["radar"]', NULL, 'published', '2026-12-04T09:32:23.187Z', '2026-12-04T09:32:23.187Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://huggingface.co/blog/allenai/molmo3', 'Hugging Face Blog', 1, '> [!NOTE]
> **Source:** [Hugging Face Blog](https://huggingface.co/blog/allenai/molmo3) · **Topic:** `AI` · **Published:** Dec 3, 2026

## Overview

Automatically curated engineering article from Hugging Face Blog matching your subscribed "AI" topic.

## Key Metadata

- **Focus Area:** AI
- **Detected Tags:** `AI`
- **Origin Link:** [Read full article on Hugging Face Blog](https://huggingface.co/blog/allenai/molmo3)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('network-part-1-osi-tcpip-ip-subnetting-cidr', 'Computer Networking Essentials (Part 1): OSI vs TCP/IP, IP Addressing, CIDR & NAT', 'How data is encapsulated across OSI & TCP/IP layers, reading CIDR subnet masks, and how NAT translates private VPC IPs to the public internet.', 'network', '["networking","osi-model","tcp-ip","cidr","nat"]', NULL, 'published', '2026-12-03T06:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Computer Networking Essentials', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Every request wraps payload inside TCP segments, IP packets, and Ethernet frames (`L7 -> L4 -> L3 -> L2`), while **CIDR** partitions IP ranges and **NAT** maps private subnets to public gateways.

## OSI (7 Layers) vs TCP/IP (4 Layers)

| OSI Layer | TCP/IP Layer | Key Protocols / Hardware | PDU |
| :--- | :--- | :--- | :--- |
| 7. Application / 6. Presentation / 5. Session | **Application** | HTTP, DNS, gRPC, TLS | Data |
| 4. Transport | **Transport** | TCP, UDP, QUIC | Segment / Datagram |
| 3. Network | **Internet** | IPv4, IPv6, ICMP, BGP Routers | Packet |
| 2. Data Link / 1. Physical | **Link** | Ethernet, Wi-Fi, ARP, Switches | Frame / Bits |

```mermaid
flowchart LR
    App["L7 HTTP Payload"] --> TCP["L4 TCP Header (Src/Dst Port)"]
    TCP --> IP["L3 IP Header (Src/Dst IP)"]
    IP --> Eth["L2 Ethernet Frame (MAC)"]
    Eth --> Wire["L1 Wire / Fiber"]
```

## CIDR Subnetting & Private Ranges (RFC 1918)

A CIDR block like `10.0.1.0/24` fixes the leading **24 bits** as the network prefix, leaving $32 - 24 = 8$ host bits ($2^8 = 256$ total addresses; cloud VPCs typically reserve 5 addresses, leaving 251 usable IPs). Common private CIDRs: `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`.

## NAT & Conntrack Essentials

A **NAT Gateway** translates private pod/VM IPs (`10.0.1.42:54321`) to its public elastic IP (`203.0.113.5:54321`) using an in-memory **conntrack** table so return packets route back to the right private host.

## Recommended Sources

- [GeeksforGeeks — Computer Network Tutorials & OSI Model](https://www.geeksforgeeks.org/computer-network-tutorials/)
- [Cloudflare Learning Center — What Is NAT & IP Addressing](https://www.cloudflare.com/learning/network-layer/what-is-the-network-layer/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('network-part-2-tcp-handshake-congestion-udp-quic', 'Computer Networking Essentials (Part 2): TCP Handshake, Congestion Control, UDP & QUIC', 'Inside TCP''s 3-way handshake, sliding window flow control, Head-of-Line blocking, and how Google''s QUIC over UDP eliminates HoL stalls.', 'network', '["tcp","udp","quic","networking"]', NULL, 'published', '2026-12-03T06:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Computer Networking Essentials', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** TCP gives ordered reliable byte streams (`SYN -> SYN-ACK -> ACK`), but one dropped packet stalls all multiplexed streams (**Head-of-Line blocking**); **QUIC** rebuilds independent streams over UDP to fix it.

## TCP vs UDP vs QUIC

| Property | TCP | UDP | QUIC (RFC 9000) |
| :--- | :--- | :--- | :--- |
| **Connection setup** | 1-RTT (`SYN`, `SYN-ACK`, `ACK`) | Connectionless (0-RTT) | 1-RTT combined transport + TLS 1.3 (0-RTT resume) |
| **Reliability & Order** | Guaranteed strict ordered stream | Best-effort unordered datagrams | Reliable & ordered **per independent stream** |
| **Head-of-Line Blocking** | Yes — 1 lost packet stalls entire socket | None | Eliminated across independent streams |
| **Connection Migration** | Breaks if client IP changes (Wi-Fi -> 5G) | Stateless | Uses `Connection ID` — survives Wi-Fi/5G handoff |

```mermaid
sequenceDiagram
    autonumber
    participant C as "Client"
    participant S as "Server"
    C->>S: "TCP SYN (seq=x)"
    S-->>C: "TCP SYN-ACK (seq=y, ack=x+1)"
    C->>S: "TCP ACK (ack=y+1) + TLS ClientHello"
```

## Flow Control vs Congestion Control

- **Flow Control (`rwnd`)**: Receiver advertises free socket buffer space so a fast sender never overwhelms a slow consumer.
- **Congestion Control (`cwnd`)**: Sender estimates network capacity (Cubic, BBR) using slow start and packet loss/RTT signals so links don''t collapse under congestion.

## Key Pitfalls & Takeaways

- **TIME_WAIT Exhaustion**: Closing thousands of short-lived outbound TCP connections per second leaves sockets in `TIME_WAIT` (ephemeral port starvation). Always use **persistent HTTP keep-alive connection pools** between microservices!

## Recommended Sources

- [Cloudflare Learning Center — What Is QUIC & TCP/UDP](https://www.cloudflare.com/learning/performance/what-is-http3/)
- [GeeksforGeeks — TCP 3-Way Handshake & Congestion Control](https://www.geeksforgeeks.org/tcp-3-way-handshake-process/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('network-part-3-dns-anycast-tls13-https', 'Computer Networking Essentials (Part 3): DNS, Anycast Routing & TLS 1.3 Handshake', 'How recursive DNS resolves hostnames, how Anycast routes users to the nearest edge POP, and how TLS 1.3 achieves encrypted 1-RTT handshakes.', 'network', '["dns","tls","https","anycast","security"]', NULL, 'published', '2026-12-03T06:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Computer Networking Essentials', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** DNS translates names to IPs using hierarchical caches (`TTL`), **Anycast** routes users to the closest POP sharing the same IP via BGP, and **TLS 1.3** encrypts connections in 1 round-trip with forward secrecy.

## How DNS Resolution Works

1. Browser checks local OS / resolver cache (`1.1.1.1` or `8.8.8.8`).
2. On a cache miss, the **Recursive Resolver** queries **Root (`.`)** -> **TLD (`.com`)** -> **Authoritative Nameserver** for `api.example.com`.
3. Key DNS Records: `A` (IPv4), `AAAA` (IPv6), `CNAME` (alias—never place on zone apex!), `MX` (mail), `TXT` (SPF/DKIM/domain verification).

```mermaid
flowchart LR
    Client["Client"] --> Rec["Recursive Resolver (1.1.1.1)"]
    Rec -->|"1. Where is .com?"| Root["Root Server"]
    Rec -->|"2. Where is example.com?"| TLD["TLD Server (.com)"]
    Rec -->|"3. IP of api.example.com?"| Auth["Authoritative NS"]
```

## Anycast & TLS 1.3

- **Anycast**: Multiple global data centers announce the **exact same IP prefix** via BGP. Internet routers automatically forward user packets to the topologically nearest edge POP—powering Cloudflare DNS (`1.1.1.1`) and global DDoS absorption.
- **TLS 1.3**: Drops legacy RSA key exchange (guaranteeing **Perfect Forward Secrecy** via Ephemeral Diffie-Hellman `ECDHE`), removes weak ciphers, and finishes encryption negotiation in **1-RTT** (vs 2-RTT in TLS 1.2).

```bash
# Inspect live DNS & TLS handshake timing
dig +short api.cloudflare.com
curl -w "dns=%{time_namelookup}s tcp=%{time_connect}s tls=%{time_appconnect}s ttfb=%{time_starttransfer}s\n" -o /dev/null -s https://cloudflare.com
```

## Recommended Sources

- [Cloudflare Learning Center — How DNS & TLS 1.3 Work](https://www.cloudflare.com/learning/dns/what-is-dns/)
- [Cloudflare Learning Center — What Is Anycast?](https://www.cloudflare.com/learning/cdn/glossary/anycast-network/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('network-part-4-http1-http2-http3-proxies-cdn-load-balancing', 'Computer Networking Essentials (Part 4): HTTP/1.1 vs HTTP/2 vs HTTP/3, Proxies & Load Balancers', 'How HTTP evolved across multiplexing and QUIC, Forward vs Reverse Proxies, CDN edge caching, and Layer 4 vs Layer 7 load balancing.', 'network', '["http2","http3","load-balancer","cdn","reverse-proxy"]', NULL, 'published', '2026-12-03T06:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Computer Networking Essentials', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** HTTP/2 added stream multiplexing and HPACK over one TCP connection; **HTTP/3** moved to **QUIC/UDP** to remove TCP Head-of-Line stalls; Reverse Proxies and L4/L7 Load Balancers terminate TLS and distribute origin load.

## HTTP Evolution at a Glance

| Version | Transport | Multiplexing | Header Compression | Key Limitation / Breakthrough |
| :--- | :--- | :--- | :--- | :--- |
| **HTTP/1.1** | TCP | 1 active req/socket (browsers open ~6 sockets) | Plaintext repeated headers | Head-of-line blocking at HTTP layer |
| **HTTP/2** | TCP | Multiple parallel streams on 1 TCP connection | **HPACK** binary framing | Still suffers **TCP** Head-of-Line packet loss stall |
| **HTTP/3** | **QUIC (UDP)** | Independent streams without cross-stream blocking | **QPACK** | Eliminates TCP HoL + faster mobile handoffs |

```mermaid
flowchart LR
    User["Global User"] --> CDN["Edge CDN / WAF (HTTP/3)"]
    CDN -->|Cache Miss| L4["L4 LB (IP + Port Passthrough)"]
    L4 --> L7["L7 Reverse Proxy (NGINX / Envoy)"]
    L7 -->|Health-Checked Pool| Origin["Backend Pods"]
```

## Forward vs Reverse Proxy & L4 vs L7 Load Balancing

- **Forward Proxy** sits in front of **clients** (corporate egress filtering, privacy VPNs).
- **Reverse Proxy** sits in front of **origin servers** (NGINX, Envoy, Cloudflare), handling TLS termination, compression, rate limiting, and routing (`/api/*` vs `/static/*`).
- **L4 Load Balancer** inspects only IP + Port (extremely high packet throughput, no TLS decryption needed); **L7 Load Balancer** parses HTTP headers/paths/cookies to perform canary routing, sticky sessions, and retry policies.

## Key Takeaways

- Pair CDN `Cache-Control: public, max-age=31536000, immutable` on hashed static assets with short `s-maxage` + `stale-while-revalidate` on cacheable public APIs.

## Recommended Sources

- [Cloudflare Learning Center — HTTP/3 & Reverse Proxies](https://www.cloudflare.com/learning/cdn/glossary/reverse-proxy/)
- [MDN Web Docs — Evolution of HTTP](https://developer.mozilla.org/en-US/docs/Web/HTTP/Basics_of_HTTP/Evolution_of_HTTP)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('new-to-the-web-platform-in-september', 'New to the web platform in September', 'Discover some of the interesting features that have landed in stable and beta web browsers during September 2026.', 'frontend', '["radar"]', NULL, 'published', '2026-12-04T08:37:57.091Z', '2026-12-04T08:37:57.091Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://web.dev/blog/web-platform-09-2026?hl=en', 'web.dev Engineering', 1, '> [!NOTE]
> **Source:** [web.dev Engineering](https://web.dev/blog/web-platform-09-2026?hl=en) · **Topic:** `Frontend` · **Published:** Oct 2, 2026

## Overview

Discover some of the interesting features that have landed in stable and beta web browsers during September 2026.

## Key Metadata

- **Focus Area:** Frontend
- **Detected Tags:** `Frontend`
- **Origin Link:** [Read full article on web.dev Engineering](https://web.dev/blog/web-platform-09-2026?hl=en)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('post-quantum-ssh-on-the-hub', 'Post-quantum SSH on the Hub', 'Curated from Hugging Face Blog', 'ai', '["radar"]', NULL, 'published', '2026-12-08T09:09:27.532Z', '2026-12-08T09:09:27.532Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://huggingface.co/blog/ssh-post-quantum', 'Hugging Face Blog', 1, '> [!NOTE]
> **Source:** [Hugging Face Blog](https://huggingface.co/blog/ssh-post-quantum) · **Topic:** `AI` · **Published:** Dec 8, 2026

## Overview

Automatically curated engineering article from Hugging Face Blog matching your subscribed "AI" topic.

## Key Metadata

- **Focus Area:** AI
- **Detected Tags:** `AI`
- **Origin Link:** [Read full article on Hugging Face Blog](https://huggingface.co/blog/ssh-post-quantum)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('project-quantum-leap-cloudflare-will-be-fully-post-quantum-in-2027', 'Project Quantum Leap: Cloudflare will be fully post-quantum in 2027', 'Cloudflare spent almost a decade helping push the industry to post-quantum cryptography. Now that AI-accelerated research has made the move to post-quantum even more urgent we’ve m', 'network', '["radar","cryptography","post-quantum cryptography","security"]', NULL, 'published', '2026-12-04T08:37:55.739Z', '2026-12-04T08:37:55.739Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://blog.cloudflare.com/project-quantum-leap/', 'Cloudflare Blog', 1, '> [!NOTE]
> **Source:** [Cloudflare Blog](https://blog.cloudflare.com/project-quantum-leap/) · **Topic:** `Network` · **Published:** Dec 3, 2026 · **Author:** JP Aumasson

## Overview

Cloudflare spent almost a decade helping push the industry to post-quantum cryptography. Now that AI-accelerated research has made the move to post-quantum even more urgent we’ve moved our deadline to be fully post-quantum from 2029 to 2027.

## Key Metadata

- **Focus Area:** Network
- **Detected Tags:** `cryptography`, `post-quantum cryptography`, `security`
- **Origin Link:** [Read full article on Cloudflare Blog](https://blog.cloudflare.com/project-quantum-leap/)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('show-hn-antfly-distributed-multimodal-search-and-memory-and-graphs-in-go', 'Show HN: Antfly: Distributed, Multimodal Search and Memory and Graphs in Go', 'Trending Hacker News engineering discussion (107 points, 40 comments). Curated automatically via Algolia HN API.', 'data-structures', '["radar","hacker-news","engineering"]', NULL, 'published', '2026-12-04T08:39:41.086Z', '2026-12-04T08:39:41.086Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://github.com/antflydb/antfly', 'Hacker News · Systems', 1, '> [!NOTE]
> **Source:** [Hacker News · Systems](https://github.com/antflydb/antfly) · **Topic:** `Data Structures` · **Published:** Mar 17, 2026 · **Author:** kingcauchy

## Overview

Trending Hacker News engineering discussion (107 points, 40 comments). Curated automatically via Algolia HN API.

## Key Metadata

- **Focus Area:** Data Structures
- **Detected Tags:** `hacker-news`, `engineering`
- **Origin Link:** [Read full article on Hacker News · Systems](https://github.com/antflydb/antfly)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('show-hn-minikv-distributed-key-value-and-object-store-in-rust-raft-s3-api', 'Show HN: Minikv – Distributed key-value and object store in Rust (Raft, S3 API)', 'Trending Hacker News engineering discussion (71 points, 38 comments). Curated automatically via Algolia HN API.', 'system-design', '["radar","hacker-news","engineering"]', NULL, 'published', '2026-12-04T12:11:45.754Z', '2026-12-04T12:11:45.754Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://github.com/whispem/minikv', 'Hacker News · Systems', 1, '> [!NOTE]
> **Source:** [Hacker News · Systems](https://github.com/whispem/minikv) · **Topic:** `System Design` · **Published:** Feb 3, 2026 · **Author:** whispem

## Overview

Trending Hacker News engineering discussion (71 points, 38 comments). Curated automatically via Algolia HN API.

## Key Metadata

- **Focus Area:** System Design
- **Detected Tags:** `hacker-news`, `engineering`
- **Origin Link:** [Read full article on Hacker News · Systems](https://github.com/whispem/minikv)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('solving-multi-color-nonograms-in-ol-k-forward-backward-dp-zero-gap-color-rules-1-ply-lookahead-in-typescript', 'Solving Multi-Color Nonograms in O(L K): Forward-Backward DP, Zero-Gap Color Rules & 1-Ply Lookahead in TypeScript', 'Most Nonogram solvers you find online handle monochrome puzzles by enumerating candidate line...', 'algorithms', '["radar","typescript","algorithms","webdev","gamedev"]', NULL, 'published', '2026-12-04T12:11:45.748Z', '2026-12-04T12:11:45.748Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://dev.to/kaiyilu/solving-multi-color-nonograms-in-olxk-forward-backward-dp-zero-gap-color-rules-1-ply-53e5', 'Dev.to · Algorithms & DS', 1, '> [!NOTE]
> **Source:** [Dev.to · Algorithms & DS](https://dev.to/kaiyilu/solving-multi-color-nonograms-in-olxk-forward-backward-dp-zero-gap-color-rules-1-ply-53e5) · **Topic:** `Algorithms` · **Published:** Dec 3, 2026 · **Author:** kaiyilu

## Overview

Most Nonogram solvers you find online handle monochrome puzzles by enumerating candidate line...

## Key Metadata

- **Focus Area:** Algorithms
- **Detected Tags:** `typescript`, `algorithms`, `webdev`, `gamedev`
- **Origin Link:** [Read full article on Dev.to · Algorithms & DS](https://dev.to/kaiyilu/solving-multi-color-nonograms-in-olxk-forward-backward-dp-zero-gap-color-rules-1-ply-53e5)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('specter3-embeddings-for-scientific-search-and-patent-retrieval', 'SPECTER3: Embeddings for scientific search and patent retrieval', 'Curated from Hugging Face Blog', 'ai', '["radar"]', NULL, 'published', '2026-12-08T22:29:41.477Z', '2026-12-08T22:29:41.477Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://huggingface.co/blog/allenai/specter3', 'Hugging Face Blog', 1, '> [!NOTE]
> **Source:** [Hugging Face Blog](https://huggingface.co/blog/allenai/specter3) · **Topic:** `AI` · **Published:** Dec 9, 2026

## Overview

Automatically curated engineering article from Hugging Face Blog matching your subscribed "AI" topic.

## Key Metadata

- **Focus Area:** AI
- **Detected Tags:** `AI`
- **Origin Link:** [Read full article on Hugging Face Blog](https://huggingface.co/blog/allenai/specter3)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('spring-office-hours-podcast-s5e32-discover-spring-ai-agent-with-sebastien-deleuze', 'Spring Office Hours Podcast: S5E32 - Discover Spring AI Agent with Sébastien Deleuze', 'Join Dan Vega and DaShaun Carter for the latest updates from the Spring Ecosystem. This week, Dan and DaShaun are joined by Sébastien Deleuze to discover Spring AI Agent, a new pro', 'java', '["radar"]', NULL, 'published', '2026-12-08T09:09:27.537Z', '2026-12-08T09:09:27.537Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://spring.io/blog/2026/12/07/spring-office-hours-podcast-S5E32', 'Spring Engineering Blog', 1, '> [!NOTE]
> **Source:** [Spring Engineering Blog](https://spring.io/blog/2026/12/07/spring-office-hours-podcast-S5E32) · **Topic:** `Java` · **Published:** Dec 7, 2026 · **Author:** danvega

## Overview

Join Dan Vega and DaShaun Carter for the latest updates from the Spring Ecosystem. This week, Dan and DaShaun are joined by Sébastien Deleuze to discover Spring AI Agent, a new project from the Spring team. It brings type-safe agents, graph-based orchestration, durable execution and A2A support to Java and Kotlin. Its streaming APIs are designed for Virtual Threads with stream-source. You can join the live stream to ask questions or catch the replay on your favorite podcast platform.

 Show Notes

 Introducing Spring AI Agent: Type-Safe Agentic Foundations for Java and Kotlin

 Introducing Stream-Source: Virtual-Thread Friendly Data Streaming

 Spring AI Agent on GitHub

 What Spring AI Agent Means for Koog Users (JetBrains)

 MCP Java SDK: Introduce a unified Virtual Threads friendly API

 Datadog State of Java

 Sébastien Deleuze

 The show:

 springofficehours.io - episodes, schedule,

## Key Metadata

- **Focus Area:** Java
- **Detected Tags:** `Java`
- **Origin Link:** [Read full article on Spring Engineering Blog](https://spring.io/blog/2026/12/07/spring-office-hours-podcast-S5E32)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('sysdesign-part-1-estimation-latency-numbers-scaling', 'System Design Interview Roadmap (Part 1): Capacity Estimation, Latency Numbers & Scaling', 'Back-of-the-envelope QPS, storage, and bandwidth math, orders-of-magnitude latency intuition, and stateless horizontal scaling fundamentals.', 'system-design', '["system-design","capacity-estimation","scalability","latency"]', NULL, 'published', '2026-12-03T11:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'System Design Interview Roadmap', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Good system design starts with order-of-magnitude estimation: convert Daily Active Users to **QPS** (`1 day ≈ 86,400s ≈ 10^5s`), multiply peak spikes by `3×–5×`, and remember RAM is ~100× faster than SSD and ~1,000× faster than cross-continent RTT.

## Back-of-the-Envelope Shortcuts

- **Seconds in a day**: $86,400 \approx 10^5$ seconds ($10\text{M req/day} \approx 100\text{ avg QPS}$; peak $\approx 300\text{–}500\text{ QPS}$).
- **Storage over 5 years**: $\text{Daily Writes} \times \text{Payload Bytes} \times 365 \times 5 \approx \text{writes/day} \times 1,825$.
- **Bandwidth**: $\text{QPS} \times \text{Avg Payload KB}$.

## Latency Orders of Magnitude Every Engineer Should Know

| Operation | Typical Order of Magnitude | Takeaway |
| :--- | :--- | :--- |
| L1/L2 CPU cache reference | ~1–10 nanoseconds | Contiguous arrays crush pointer chasing |
| Main RAM read | ~100 nanoseconds | In-memory structures are ultra-fast |
| Redis / Memcached network hop (same AZ) | ~0.5–1 millisecond | Ideal for hot read caches & rate limiters |
| NVMe SSD sequential read | ~0.1–1 millisecond | Commit logs (Kafka WAL) stay sequential |
| Cross-continent network round-trip | ~50–150 milliseconds | Push static/cache reads to edge CDN POPs |

```mermaid
flowchart LR
    Req["Traffic Grows 10x"] --> Stateless["Stateless Web / API Tiers (Horizontal Autoscale)"]
    Stateless --> Cache["Redis Cache + CDN Offload"]
    Cache --> DBScale["Read Replicas -> Partitioning / Sharding"]
```

## Vertical vs Horizontal Scaling

Scale **vertically** first when simplicity matters (bigger DB primary), and design **stateless** API servers from day one (no sticky local sessions) so adding pods behind a Load Balancer scales **horizontally** effortlessly.

## Recommended Sources

- [System Design Primer — GitHub](https://github.com/donnemartin/system-design-primer)
- [ByteByteGo — Back-of-the-Envelope Estimation](https://bytebytego.com/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('sysdesign-part-2-cap-theorem-consistency-raft-consensus', 'System Design Interview Roadmap (Part 2): CAP Theorem, PACELC, Quorums & Raft', 'Demystifying CAP & PACELC trade-offs during partitions and normal latency, Dynamo-style quorums (W + R > N), and Raft leader election.', 'system-design', '["cap-theorem","raft","consensus","distributed-systems"]', NULL, 'published', '2026-12-03T11:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Math","Code"]', 0, 'System Design Interview Roadmap', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Because network partitions (**P**) are inevitable in distributed systems, stores trade **Consistency (CP)** vs **Availability (AP)** under failure (**CAP**)—and under normal operation trade **Latency** vs **Consistency (PACELC)**.

## CAP & PACELC Theorems

- **CP Systems** (`etcd`, `ZooKeeper`, `PostgreSQL` sync): Refuse writes on minority partitions rather than returning stale/divergent data.
- **AP Systems** (`Cassandra`, `DynamoDB` eventual): Accept writes on reachable nodes and reconcile conflicts later via vector clocks or LWW (Last-Write-Wins).
- **PACELC**: Even when there is **no** partition (**E**lse), synchronous replication adds **L**atency to achieve **C**onsistency!

```mermaid
flowchart TD
    Part{"Network Partition (P)?"} -->|Yes| CP_AP{"Choose CP or AP"}
    CP_AP -- "Financial / Locks" --> CP["CP: Reject Minority Writes (etcd / Raft)"]
    CP_AP -- "Cart / Feeds" --> AP["AP: Stay Available + Reconcile Later"]
    Part -->|No Partition| LC{"Trade Latency vs Consistency"}
```

## Quorum Math & Raft Consensus

In leaderless Dynamo-style clusters with $N$ replicas, write quorum $W$, and read quorum $R$, **strong read-your-write overlap** holds when:

$$
W + R > N
$$

(Common setting: $N=3, W=2, R=2$). Meanwhile, consensus systems like **etcd**, **Consul**, and **Kafka KRaft** use **Raft**—splitting time into numbered **terms**, electing a single **Leader** via majority votes ($\lfloor N/2 \rfloor + 1$), and committing log entries only once replicated to a majority.

## Recommended Sources

- [The Secret Lives of Data — Visual Raft Guide](https://thesecretlivesofdata.com/raft/)
- [Designing Data-Intensive Applications — Consistency & Consensus](https://dataintensive.net/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('sysdesign-part-3-snowflake-ids-distributed-locks-consistent-hashing', 'System Design Interview Roadmap (Part 3): Snowflake IDs, Consistent Hashing & Distributed Locks', 'Core distributed building blocks: 64-bit time-sortable Snowflake IDs, Consistent Hashing rings with virtual nodes, and safe Redis fencing tokens.', 'system-design', '["consistent-hashing","snowflake-id","distributed-locks","system-design"]', NULL, 'published', '2026-12-03T11:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'System Design Interview Roadmap', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** **Snowflake IDs** generate time-ordered unique 64-bit integers without a central DB bottleneck; **Consistent Hashing** moves only $\approx 1/N$ keys on node scaling; **Distributed Locks** require **fencing tokens** to stay safe under GC pauses.

## 1. Snowflake 64-Bit Distributed IDs

Random UUIDv4 keys fragment B-Tree indexes on insert. **Snowflake** packs a `41-bit` millisecond timestamp + `10-bit` worker ID + `12-bit` per-ms sequence (`4,096` IDs/ms per node) into a single sortable `BIGINT` (`long`). (Alternatively, **UUIDv7** achieves sortable timestamps in standard 128-bit UUIDs.)

## 2. Consistent Hashing Ring

Modulo hashing (`hash(key) % N`) remaps almost every key when $N$ changes. **Consistent Hashing** places servers (using **virtual nodes** for even balance) and keys onto a `[0, 2^32 - 1]` ring—each key belongs to the first node clockwise, so adding a node moves only $\approx 1/N$ of keys.

```mermaid
flowchart LR
    LockSvc["Lock Service (etcd / ZooKeeper)"] -->|"1. Grant Lease + Monotonic Token = 33"| WorkerA["Worker A"]
    WorkerA -.->|"Long GC Pause -> Lease Expires"| Storage["Storage Server"]
    LockSvc -->|"2. Grant Lease + Token = 34"| WorkerB["Worker B"]
    WorkerB -->|"Write with Token 34 -> Accepted"| Storage
    WorkerA -->|"Stale Write with Token 33 -> REJECTED!"| Storage
```

## 3. Distributed Locks & Fencing Tokens

Never rely purely on Redis `SET key val NX PX 10000` for correctness-critical mutual exclusion: if Worker A freezes in a 15-second GC pause, its lock expires, Worker B acquires the lock, and Worker A wakes up and corrupts storage! Always attach a monotonically increasing **Fencing Token** checked by the downstream database (`WHERE last_fence_token < :incoming`).

## Recommended Sources

- [Martin Kleppmann — How to Do Distributed Locking](https://martin.kleppmann.com/2016/02/08/how-to-do-distributed-locking.html)
- [ByteByteGo — Consistent Hashing Explained](https://bytebytego.com/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('sysdesign-part-4-classic-blueprints-url-shortener-feed-chat', 'System Design Interview Roadmap (Part 4): 4 Classic Blueprints (URL Shortener, Feed, Chat, Notifications)', 'Concise architectural blueprints and trade-offs for the 4 most common system design interviews: URL Shortener, Social Feed, Chat, and Notification Engine.', 'system-design', '["system-design","architecture","interview","blueprints"]', NULL, 'published', '2026-12-03T11:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'System Design Interview Roadmap', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** System design interviews test trade-off clarity, not memorization—know read/write ratio skew, fan-out strategies, stateful vs stateless tiers, and failure resilience across these 4 canonical architectures.

## Blueprint Comparison Matrix

| System | Primary Bottleneck | Key Architectural Choice | Core Storage / Transport |
| :--- | :--- | :--- | :--- |
| **1. URL Shortener** | 100:1 read-heavy redirects | Base62-encoded Snowflake/Counter ID (`7 chars` -> `62^7 ≈ 3.5T` URLs) + `301`/`302` cache | Redis hot cache + Postgres/DynamoDB |
| **2. Social News Feed** | Celebrity fan-out spikes | **Hybrid Fan-Out**: Push-on-write for normal users (`<10k` followers); Pull-on-read for celebrities | Redis Timeline ZSETs + Kafka fan-out workers |
| **3. Real-Time Chat** | Persistent stateful sockets + delivery order | WebSocket Gateways mapped via Redis session registry (`userId -> gatewayPod`) + per-chat sequence ID | WebSockets + Kafka + Cassandra/Postgres |
| **4. Notification System** | Third-party rate limits & bursts | Per-channel queues (**Email / SMS / Push**) + DLQ retries + user preference & dedup store | Kafka/RabbitMQ + Redis dedup + Provider Adapters |

```mermaid
flowchart LR
    Post["New Post Created"] --> Check{"Author Followers > 10k?"}
    Check -- "No (Normal User)" --> Push["Fan-Out on Write -> Push to Follower Redis Timelines"]
    Check -- "Yes (Celebrity)" --> Pull["Skip Fan-Out -> Merge Dynamically on Reader Fetch"]
```

## Interview Delivery Checklist (45-Minute Framework)

1. **Clarify Scope & Estimations (5m)**: Ask QPS, read/write ratio, latency SLA, and durability requirements.
2. **High-Level Diagram & APIs (10m)**: Define clean REST/gRPC/WebSocket contracts and core data model.
3. **Deep Dives on Bottlenecks (20m)**: Partitioning, caching, hot-key mitigation, idempotency, Outbox/DLQs.
4. **Failures & Observability (10m)**: What breaks if Redis, Kafka, or one AZ goes down?

## Recommended Sources

- [System Design Primer — Classic Solutions](https://github.com/donnemartin/system-design-primer)
- [ByteByteGo — System Design Interview Guides](https://bytebytego.com/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('the-evolution-of-etcd-storage-a-distributed-etc-in-ram-v01-v04', 'The Evolution of etcd Storage: A Distributed /etc in RAM (v0.1 - v0.4)', 'How CoreOS''s small-config workload shaped etcd''s earliest storage engine: an in-memory directory tree, goraft consensus, JSON snapshots, and the limitations that led to etcd v2.', 'database', '["radar","etcd","distributedsystems","database","storage"]', NULL, 'published', '2026-12-04T09:32:23.190Z', '2026-12-04T09:32:23.190Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://dev.to/frosnerd/the-evolution-of-etcd-storage-a-distributed-etc-in-ram-v01-v04-3d3o', 'Dev.to · Database', 1, '> [!NOTE]
> **Source:** [Dev.to · Database](https://dev.to/frosnerd/the-evolution-of-etcd-storage-a-distributed-etc-in-ram-v01-v04-3d3o) · **Topic:** `Database` · **Published:** Nov 28, 2026 · **Author:** Frank Rosner

## Overview

How CoreOS''s small-config workload shaped etcd''s earliest storage engine: an in-memory directory tree, goraft consensus, JSON snapshots, and the limitations that led to etcd v2.

## Key Metadata

- **Focus Area:** Database
- **Detected Tags:** `etcd`, `distributedsystems`, `database`, `storage`
- **Origin Link:** [Read full article on Dev.to · Database](https://dev.to/frosnerd/the-evolution-of-etcd-storage-a-distributed-etc-in-ram-v01-v04-3d3o)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('thiet-ke-distributed-rate-limiter-redis-lua', 'Thiết kế Distributed Rate Limiter với Redis và Lua Script', 'Phân tích kiến trúc Token Bucket phân tán, khắc phục Race Condition bằng Lua script nguyên tử trên Redis và chiến lược Fail-Open trong hệ thống Java Spring Boot.', 'backend', '["redis","lua","rate-limiter","distributed-systems","vietnamese"]', '/api/media/images/system-architecture-sample.svg', 'published', '2026-12-03T10:30:00.000Z', '2026-12-04T08:00:00.000Z', 4, '["Diagram","Math","Code"]', 0, NULL, NULL, 'vi', 'designing-distributed-rate-limiter', NULL, NULL, 0, '## Tại sao Rate Limiter phân tán lại khó?

Khi hệ thống backend chỉ chạy trên một instance duy nhất, việc giới hạn request bằng `ConcurrentHashMap` hay `AtomicLong` rất đơn giản. Tuy nhiên, ngay khi chúng ta scale ngang ra nhiều node phía sau Load Balancer, trạng thái bộ đếm trong RAM của từng node bị tách rời.

Nếu thực hiện hai lệnh Redis rời rạc (`GET` rồi `SET`), hệ thống sẽ gặp **Race Condition** khi hàng trăm request đến cùng một millisecond — nhiều luồng cùng đọc một giá trị `tokens` cũ và cho phép vượt ngưỡng.

> [!IMPORTANT]
> Trong hệ thống phân tán, thao tác **kiểm tra token còn lại** và **trừ token** phải diễn ra trong cùng một bước nguyên tử (*atomic*). Redis bảo đảm mỗi **Lua Script** thực thi đơn luồng hoàn toàn trên shard của nó mà không bị xen ngang.

---

## Kiến trúc Token Bucket với Redis + Lua

```mermaid
sequenceDiagram
    participant C as "Client (Mobile / Web)"
    participant GW as "API Gateway (Spring Boot)"
    participant R as "Redis Cluster (Lua Atomic)"
    participant S as "Order Microservice"

    C->>GW: "GET /api/v1/orders"
    GW->>R: "EVALSHA rate_limit.lua (key, now_ms, capacity, rate)"
    alt "Con token (tokens >= 1)"
        R-->>GW: "{1, remaining_tokens}"
        GW->>S: "Forward Request"
        S-->>C: "200 OK"
    else "Het token (tokens < 1)"
        R-->>GW: "{0, retry_after_ms}"
        GW-->>C: "429 Too Many Requests + Retry-After"
    end
```

---

## Lua Script nguyên tử (Atomic Token Bucket)

Thay vì dùng cron job để nạp lại token định kỳ (tốn I/O và dễ lệch pha), ta tính toán lượng token được nạp thêm **theo thời gian thực (*lazy refill*)** ngay trong Lua script dựa trên `redis.call(''TIME'')` hoặc `now_ms`:

```lua
-- KEYS[1] = rate_limit:{user_id}
-- ARGV[1] = capacity (suc chua toi da)
-- ARGV[2] = refill_rate_per_ms (toc do nap moi ms)
-- ARGV[3] = now_ms (timestamp hien tai)
-- ARGV[4] = requested (thuong la 1)

local key = KEYS[1]
local capacity = tonumber(ARGV[1])
local rate = tonumber(ARGV[2])
local now = tonumber(ARGV[3])
local requested = tonumber(ARGV[4])

local data = redis.call("HMGET", key, "tokens", "last_refill")
local tokens = tonumber(data[1])
local last_refill = tonumber(data[2])

if tokens == nil then
  tokens = capacity
  last_refill = now
end

local elapsed = math.max(0, now - last_refill)
tokens = math.min(capacity, tokens + (elapsed * rate))

local allowed = 0
if tokens >= requested then
  tokens = tokens - requested
  allowed = 1
end

redis.call("HMSET", key, "tokens", tokens, "last_refill", now)
local ttl_ms = math.ceil((capacity / rate) * 2)
redis.call("PEXPIRE", key, ttl_ms)

return { allowed, math.floor(tokens) }
```

### Công thức tính toán năng lực chịu tải

Với cấu hình dung lượng thùng chứa $C$ (*capacity*), tốc độ nạp $r$ (token/giây) và lưu lượng đến trung bình $\lambda$:

$$
T_{\text{burst}} = \frac{C}{\max(0, \lambda - r)} \quad (\text{khi } \lambda > r)
$$

---

## Tích hợp vào Spring Boot với `StringRedisTemplate`

```java
@Service
public class RedisRateLimiterService {

    private final StringRedisTemplate redisTemplate;
    private final DefaultRedisScript<List> tokenBucketScript;

    public RedisRateLimiterService(
            StringRedisTemplate redisTemplate,
            DefaultRedisScript<List> tokenBucketScript) {
        this.redisTemplate = redisTemplate;
        this.tokenBucketScript = tokenBucketScript;
    }

    public boolean tryAcquire(String clientId, int capacity, double tokensPerSecond) {
        String key = "rate_limit:" + clientId;
        double ratePerMs = tokensPerSecond / 1000.0;
        long nowMs = System.currentTimeMillis();

        try {
            List<?> result = redisTemplate.execute(
                tokenBucketScript,
                List.of(key),
                String.valueOf(capacity),
                String.valueOf(ratePerMs),
                String.valueOf(nowMs),
                "1"
            );
            return result != null && Long.valueOf(1L).equals(result.get(0));
        } catch (RedisConnectionFailureException ex) {
            // Fail-Open: uu tien tinh san sang thay vi chan nham toan bo user
            return true;
        }
    }
}
```

---

## Đánh đổi & Kinh nghiệm vận hành thực tế

| Thuộc tính | Token Bucket (Redis Lua) | Sliding Window Log | Fixed Window Counter |
| :--- | :--- | :--- | :--- |
| Hỗ trợ Burst (tăng đột biến ngắn) | Rất tốt | Hạn chế | Dễ bị tràn 2x ở ranh giới phút |
| Bộ nhớ mỗi User | Nhỏ ($O(1)$, chỉ 2 field Hash) | Cao ($O(N)$ timestamp) | Nhỏ ($O(1)$) |
| Chống Race Condition | Tuyệt đối với `EVALSHA` | Tuyệt đối nếu dùng Lua | `INCR` nguyên tử |

> [!TIP]
> **Fail-Open hay Fail-Closed?** Với các endpoint thương mại hoặc API công khai thông thường, nên chọn **Fail-Open** kết hợp Circuit Breaker ngắn khi Redis timeout để tránh biến sự cố cache thành sập toàn bộ API Gateway. Ngược lại, với endpoint OTP hoặc thanh toán nhạy cảm, hãy **Fail-Closed** hoặc fallback về bộ đếm cục bộ (*local Resilience4j RateLimiter*).
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('this-week-in-spring-december-8th-2026', 'This Week in Spring - December 8th, 2026', 'Hi, Spring fans! I’m in beautiful Brisbane for the amazing YOW! show. It’s summertime here in the southern hemisphere, so the experience is doubly great: fantastic content indoors', 'java', '["radar"]', NULL, 'published', '2026-12-08T03:07:30.688Z', '2026-12-08T03:07:30.688Z', 2, '[]', 0, NULL, NULL, 'en', NULL, 'https://spring.io/blog/2026/12/08/this-week-in-spring-december-8th-2026', 'Spring Engineering Blog', 1, '> [!NOTE]
> **Source:** [Spring Engineering Blog](https://spring.io/blog/2026/12/08/this-week-in-spring-december-8th-2026) · **Topic:** `Java` · **Published:** Dec 8, 2026 · **Author:** joshlong

## Overview

Hi, Spring fans! I’m in beautiful Brisbane for the amazing YOW! show. It’s summertime here in the southern hemisphere, so the experience is doubly great: fantastic content indoors and great fun outdoors. It’s been a bit hectic for me, though, because while all this has been happening, two projects I’ve been looking forward to for a long time finally landed: Spring AI Agent, built in collaboration with the wonderful JetBrains Koog team, and the supporting Stream Source library. As you can imagine, there’s a lot to cover, so let’s jump right into this week’s roundup.

 The New Spring AI Agent Module - YouTube - I, of course, made a video covering the release announcement, and I’ll have a deeper demo and explainer coming soon.

 Spring AI Agent Introduction and Recipes - Craig Walls introduces the new Spring AI project, Spring AI Agent, and says he’s also publishing an extra Spring AI Recip

## Key Metadata

- **Focus Area:** Java
- **Detected Tags:** `Java`
- **Origin Link:** [Read full article on Spring Engineering Blog](https://spring.io/blog/2026/12/08/this-week-in-spring-december-8th-2026)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('to-catch-an-uplift-measuring-the-impact-of-ads-on-netflix', 'To Catch an Uplift: Measuring the Impact of Ads on Netflix', 'By Colin Gray , Qianwei Shen , Yan Yang

 Opening Scene

 The Netflix Ads tier is a large and growing platform for advertisers, reaching over 250 million monthly active viewers wor', 'frontend', '["radar","surveys","causal-inference","advertising","experimentation","data-science"]', NULL, 'published', '2026-12-08T03:07:30.683Z', '2026-12-08T03:07:30.683Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://netflixtechblog.com/to-catch-an-uplift-measuring-the-impact-of-ads-on-netflix-b5f3e838b56d?source=rss----2615bd06b42e---4', 'Netflix TechBlog', 1, '> [!NOTE]
> **Source:** [Netflix TechBlog](https://netflixtechblog.com/to-catch-an-uplift-measuring-the-impact-of-ads-on-netflix-b5f3e838b56d?source=rss----2615bd06b42e---4) · **Topic:** `Frontend` · **Published:** Dec 8, 2026 · **Author:** Netflix Technology Blog

## Overview

By Colin Gray , Qianwei Shen , Yan Yang

 Opening Scene

 The Netflix Ads tier is a large and growing platform for advertisers, reaching over 250 million monthly active viewers worldwide as of mid-2026. Advertisers know that Netflix provides a unique opportunity to reach a diverse and engaged member base, but reach is not enough: they also want to accurately quantify the incremental impact of ads on key outcomes like brand awareness, purchase intent, online engagement, and conversion.

 Measuring ad effectiveness is a long-standing challenge in the industry: state-of-the-art non-experimental methods are unreliable , and geo-based methods are slow to measure. Our advertisers need quick, precise, fine-grained insights into their campaigns’ performance.

 This post summarizes how Netflix meets that need with a “ghost ads” framework. We will demonstrate how this method works, how we use it t

## Key Metadata

- **Focus Area:** Frontend
- **Detected Tags:** `surveys`, `causal-inference`, `advertising`, `experimentation`, `data-science`
- **Origin Link:** [Read full article on Netflix TechBlog](https://netflixtechblog.com/to-catch-an-uplift-measuring-the-impact-of-ads-on-netflix-b5f3e838b56d?source=rss----2615bd06b42e---4)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('transformer-attention-math-explained', 'Transformer Self-Attention Math Explained: From QKV Matrices to KV-Cache', 'Deriving scaled dot-product attention step by step, why the √d_k scaling factor prevents softmax saturation, and how autoregressive LLM inference uses a KV-cache.', 'ai', '["ai","transformers","llm","deep-learning"]', NULL, 'published', '2026-11-10T16:00:00.000Z', '2026-11-12T09:00:00.000Z', 2, '["Diagram","Math","Code"]', 0, NULL, NULL, 'en', NULL, NULL, NULL, 0, 'Modern Large Language Models rely on the Transformer decoder block, whose core primitive is **Multi-Head Self-Attention**. Instead of processing tokens sequentially like RNNs, attention computes contextual similarity across all tokens in parallel.

## Scaled Dot-Product Attention

Given query matrix $Q \in \mathbb{R}^{n \times d_k}$, key matrix $K \in \mathbb{R}^{n \times d_k}$, and value matrix $V \in \mathbb{R}^{n \times d_v}$:

$$
\text{Attention}(Q, K, V) = \text{softmax}\!\left(\frac{Q K^\top}{\sqrt{d_k}} + M\right) V
$$

Why divide by $\sqrt{d_k}$? If components of $q$ and $k$ are independent random variables with mean $0$ and variance $1$, their dot product $q \cdot k = \sum_{i=1}^{d_k} q_i k_i$ has variance $d_k$. Dividing by $\sqrt{d_k}$ restores unit variance so softmax gradients do not vanish for large head dimensions.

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
> During token-by-token generation, caching previous $K$ and $V$ tensors turns per-step attention compute from $O(n^2)$ down to $O(n)$ per generated token, making memory bandwidth the primary bottleneck in LLM serving.
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('varlock-is-joining-cloudflare', 'Varlock is joining Cloudflare', 'Varlock is joining Cloudflare to bring structured schema validation and security guardrails to environment variables. Together, we are building open standards to protect secrets ac', 'network', '["radar","acquisitions","cloudflare workers","developer platform","security"]', NULL, 'published', '2026-12-04T08:39:41.089Z', '2026-12-04T08:39:41.089Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://blog.cloudflare.com/varlock-joins-cloudflare/', 'Cloudflare Blog', 1, '> [!NOTE]
> **Source:** [Cloudflare Blog](https://blog.cloudflare.com/varlock-joins-cloudflare/) · **Topic:** `Network` · **Published:** Dec 2, 2026 · **Author:** Theo Ephraim

## Overview

Varlock is joining Cloudflare to bring structured schema validation and security guardrails to environment variables. Together, we are building open standards to protect secrets across local development, production, and AI workflows.

## Key Metadata

- **Focus Area:** Network
- **Detected Tags:** `acquisitions`, `cloudflare workers`, `developer platform`, `security`
- **Origin Link:** [Read full article on Cloudflare Blog](https://blog.cloudflare.com/varlock-joins-cloudflare/)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('welcome-qwen-4-cutting-edge-intelligence-on-device', 'Welcome Qwen 4: Cutting-edge intelligence on-device', 'Curated from Hugging Face Blog', 'ai', '["radar"]', NULL, 'published', '2026-12-04T08:37:57.090Z', '2026-12-04T08:37:57.090Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://huggingface.co/blog/qwen4', 'Hugging Face Blog', 1, '> [!NOTE]
> **Source:** [Hugging Face Blog](https://huggingface.co/blog/qwen4) · **Topic:** `AI` · **Published:** Dec 4, 2026

## Overview

Automatically curated engineering article from Hugging Face Blog matching your subscribed "AI" topic.

## Key Metadata

- **Focus Area:** AI
- **Detected Tags:** `AI`
- **Origin Link:** [Read full article on Hugging Face Blog](https://huggingface.co/blog/qwen4)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('what-happens-to-mongodb-writes-when-the-primary-dies', 'What happens to MongoDB writes when the primary dies', 'I killed a MongoDB primary mid-write with SIGKILL and measured a write outage of roughly 10.4 seconds across three trials, while asking the same primary to step down gracefully pro', 'database', '["radar","mongodb","database","devops","performance"]', NULL, 'published', '2026-12-05T18:28:25.913Z', '2026-12-05T18:28:25.913Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://dev.to/alexgeorgiev17/what-happens-to-mongodb-writes-when-the-primary-dies-4c9g', 'Dev.to · Database', 1, '> [!NOTE]
> **Source:** [Dev.to · Database](https://dev.to/alexgeorgiev17/what-happens-to-mongodb-writes-when-the-primary-dies-4c9g) · **Topic:** `Database` · **Published:** Dec 5, 2026 · **Author:** Alex Georgiev

## Overview

I killed a MongoDB primary mid-write with SIGKILL and measured a write outage of roughly 10.4 seconds across three trials, while asking the same primary to step down gracefully produced no failed writes at all.

## Key Metadata

- **Focus Area:** Database
- **Detected Tags:** `mongodb`, `database`, `devops`, `performance`
- **Origin Link:** [Read full article on Dev.to · Database](https://dev.to/alexgeorgiev17/what-happens-to-mongodb-writes-when-the-primary-dies-4c9g)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('what-sqlite-does-when-two-processes-write-at-once', 'What SQLite does when two processes write at once', 'A lot of small apps now run on SQLite in production, and the advice that comes with it is always the...', 'database', '["radar","sqlite","python","database","performance"]', NULL, 'published', '2026-12-05T12:27:33.239Z', '2026-12-05T12:27:33.239Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://dev.to/remdore/what-sqlite-does-when-two-processes-write-at-once-59m0', 'Dev.to · Database', 1, '> [!NOTE]
> **Source:** [Dev.to · Database](https://dev.to/remdore/what-sqlite-does-when-two-processes-write-at-once-59m0) · **Topic:** `Database` · **Published:** Dec 2, 2026 · **Author:** Remdore

## Overview

A lot of small apps now run on SQLite in production, and the advice that comes with it is always the...

## Key Metadata

- **Focus Area:** Database
- **Detected Tags:** `sqlite`, `python`, `database`, `performance`
- **Origin Link:** [Read full article on Dev.to · Database](https://dev.to/remdore/what-sqlite-does-when-two-processes-write-at-once-59m0)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');

INSERT OR IGNORE INTO books (slug, title, subtitle, description, category, tags_json, cover_image, accent_color, status, created_at, updated_at, chapter_order_json) VALUES ('java-backend-handbook', 'Java Backend Engineering Handbook', 'From JVM Memory Internals & GC Tuning to High-Throughput Concurrency', 'A practical engineering reference covering heap vs metaspace, G1 & ZGC garbage collection, and production concurrency patterns in modern Java.', 'java', '["java","jvm","gc","concurrency","backend"]', NULL, '#DC2626', 'published', '2026-11-15T10:00:00.000Z', '2026-11-30T14:00:00.000Z', '[]');
INSERT OR IGNORE INTO book_chapters (book_slug, slug, title, part, chapter_order, excerpt, status, created_at, updated_at, reading_time, badges_json, content) VALUES ('java-backend-handbook', '01-jvm-memory-model', 'JVM Runtime Memory Architecture & Object Allocation', 'Part I: JVM Foundations', 1, 'How Heap generations, Thread Stacks, Metaspace, and TLABs work together when a Java microservice serves requests.', 'published', '2026-11-15T10:05:00.000Z', '2026-11-15T10:05:00.000Z', 2, '["Diagram","Code"]', 'Every performance or OutOfMemory incident in a Java service comes back to where data lives inside the JVM process: **Heap**, **Metaspace**, **Thread Stacks**, or **Off-Heap Direct Buffers**.

## Memory Regions Overview

```mermaid
flowchart TB
    JVM[JVM Process Memory] --> Heap["Java Heap (-Xmx)"]
    JVM --> NonHeap[Native / Non-Heap Memory]

    Heap --> Young["Young Gen (Eden + S0/S1)"]
    Heap --> Old[Old / Tenured Gen]

    NonHeap --> Meta["Metaspace (Class Metadata)"]
    NonHeap --> CodeCache[JIT Code Cache]
    NonHeap --> Stacks[Per-Thread Stacks]
    NonHeap --> Direct[Direct ByteBuffers / Netty]
```

## Fast Object Allocation with TLAB

Creating objects on the heap must not require a global synchronization lock across 64 threads. Each thread reserves a private **Thread-Local Allocation Buffer (TLAB)** inside Eden space so `new OrderDTO()` executes as a single pointer bump (`top += size`).

```java
// Escape analysis can even eliminate heap allocation entirely
public double distance(double x1, double y1, double x2, double y2) {
    record Point(double x, double y) {}
    var p1 = new Point(x1, y1);
    var p2 = new Point(x2, y2);
    return Math.hypot(p2.x() - p1.x(), p2.y() - p1.y());
}
```

## Container Memory Sizing Checklist

> [!IMPORTANT]
> Never set `-Xmx` to 100% of your Kubernetes pod memory limit. Leave 25–30% headroom for Metaspace, thread stacks, JIT code cache, and Netty off-heap buffers so the Linux OOM killer never terminates your JVM abruptly.

```bash
java \
  -XX:InitialRAMPercentage=50.0 \
  -XX:MaxRAMPercentage=70.0 \
  -XX:+ExitOnOutOfMemoryError \
  -jar service.jar
```
');
INSERT OR IGNORE INTO book_chapters (book_slug, slug, title, part, chapter_order, excerpt, status, created_at, updated_at, reading_time, badges_json, content) VALUES ('java-backend-handbook', '02-garbage-collection-tuning', 'Garbage Collection Tuning: G1GC vs Generational ZGC', 'Part I: JVM Foundations', 2, 'Choosing between throughput-focused G1GC and sub-millisecond pause Generational ZGC in latency-sensitive APIs.', 'published', '2026-11-16T10:00:00.000Z', '2026-11-16T10:00:00.000Z', 1, '["Diagram","Code"]', 'Modern JVM garbage collectors no longer force you to choose between huge heaps and crisp P99 latencies, provided you match the collector to your workload profile.

## Collector Selection Flow

```mermaid
flowchart TD
    Start[Java 21+ Service] --> Latency{Strict P99 Pause < 2ms?}
    Latency -- Yes --> ZGC["Use Generational ZGC<br/>-XX:+UseZGC -XX:+ZGenerational"]
    Latency -- No --> Throughput{Balanced Throughput & Footprint?}
    Throughput -- Yes --> G1["Use G1GC (Default)<br/>-XX:MaxGCPauseMillis=100"]
    Throughput -- Small CLI / Batch --> Parallel[ParallelGC]
```

## Key GC Log Flags for Production

```bash
java \
  -XX:+UseZGC \
  -XX:+ZGenerational \
  -Xlog:gc*:file=/var/log/gc.log:time,uptime,level,tags:filecount=5,filesize=20M \
  -jar payment-api.jar
```

## G1GC vs Generational ZGC Summary

| Property | G1GC | Generational ZGC |
| :--- | :--- | :--- |
| Typical pause target | 50ms – 200ms | < 1ms |
| Heap size sweet spot | 4 GB – 64 GB | 8 GB – multi-TB |
| CPU overhead | Low | Slightly higher (load barriers) |
| Allocation spike safety | Evacuation failure possible | Concurrent relocation |

> [!TIP]
> Before tweaking low-level survivor ratios, measure allocation rate (`MB/sec`) with Java Flight Recorder (JFR). Reducing unnecessary temporary DTO allocations almost always beats GC flag micro-tuning.
');
INSERT OR IGNORE INTO book_chapters (book_slug, slug, title, part, chapter_order, excerpt, status, created_at, updated_at, reading_time, badges_json, content) VALUES ('java-backend-handbook', '03-concurrency-and-virtual-threads', 'Structured Concurrency & Backpressure in Production Services', 'Part II: High-Throughput Concurrency', 3, 'Combining bounded semaphores, timeouts, and structured task scopes so downstream slowness cannot exhaust upstream connections.', 'published', '2026-11-18T11:00:00.000Z', '2026-11-18T11:00:00.000Z', 1, '["Diagram","Code"]', 'Virtual threads make spawning a million concurrent tasks cheap, which exposes a new risk: without explicit **backpressure**, an API can overwhelm PostgreSQL connection pools or external payment gateways in milliseconds.

## Bounded Concurrency with Semaphores

```java
import java.util.concurrent.Semaphore;
import java.util.function.Supplier;

public class BulkheadExecutor {
    private final Semaphore permits;

    public BulkheadExecutor(int maxConcurrent) {
        this.permits = new Semaphore(maxConcurrent);
    }

    public <T> T execute(Supplier<T> task) throws InterruptedException {
        permits.acquire();
        try {
            return task.get();
        } finally {
            permits.release();
        }
    }
}
```

## Timeout Propagation Flow

```mermaid
sequenceDiagram
    participant Client
    participant API as Backend API (Deadline 500ms)
    participant Bulkhead as Semaphore (max=32)
    participant DB as Postgres Pool

    Client->>API: Request (timeout=500ms)
    API->>Bulkhead: tryAcquire(100ms)
    alt Permit Acquired
        Bulkhead->>DB: Query with remaining deadline (400ms)
        DB-->>API: Rows
        API-->>Client: 200 OK
    else Saturated
        Bulkhead-->>API: Rejected
        API-->>Client: 503 Service Unavailable (Load Shedding)
    end
```

> [!WARNING]
> Always enforce strict per-hop timeouts (`connectTimeout`, `readTimeout`, JDBC `statement_timeout`). Unbounded waits turn minor slowdowns into cascading thread and socket exhaustion.
');
INSERT OR IGNORE INTO books (slug, title, subtitle, description, category, tags_json, cover_image, accent_color, status, created_at, updated_at, chapter_order_json) VALUES ('system-design-field-guide', 'System Design Field Guide', 'Networking, Distributed Caching, Sharding & Replication Trade-offs', 'Structured architecture notes covering edge networking, Redis caching topologies, consistent hashing, and relational database scaling.', 'system-design', '["system-design","networking","redis","sharding","infra"]', NULL, '#059669', 'published', '2026-11-12T09:00:00.000Z', '2026-12-02T09:00:00.000Z', '[]');
INSERT OR IGNORE INTO book_chapters (book_slug, slug, title, part, chapter_order, excerpt, status, created_at, updated_at, reading_time, badges_json, content) VALUES ('system-design-field-guide', '01-networking-tcp-http-load-balancing', 'Networking Foundations: TCP, TLS, HTTP/3 & Load Balancing', 'Part I: Core Infrastructure', 1, 'Tracing connection lifecycles from DNS resolution and TLS 1.3 1-RTT handshakes through L4 vs L7 load balancers.', 'published', '2026-11-12T09:10:00.000Z', '2026-11-12T09:10:00.000Z', 2, '["Diagram","Code"]', 'Every distributed system runs over a network that can drop, duplicate, or reorder packets. Understanding L4 vs L7 routing and handshake costs is foundational to hitting low global tail latency.

## Edge-to-Origin Request Flow

```mermaid
flowchart LR
    Browser([Client]) -->|QUIC / HTTP3| Edge[Anycast Edge CDN]
    Edge -->|L4 DSR / Maglev| L4[L4 Load Balancer]
    L4 -->|TCP + TLS Termination| L7[Envoy / NGINX L7 Proxy]
    L7 -->|gRPC Keep-Alive Pool| Svc1[Service Replica A]
    L7 -->|gRPC Keep-Alive Pool| Svc2[Service Replica B]
```

## L4 vs L7 Load Balancing

| Feature | L4 Load Balancer (TCP/UDP) | L7 Load Balancer (HTTP/gRPC) |
| :--- | :--- | :--- |
| Packet inspection | IP + Port (5-tuple) | Headers, Cookies, URL Path, JWT |
| Throughput | Millions of PPS (kernel/eBPF/DPDK) | Lower (terminates TLS & parses HTTP) |
| Connection reuse | Connection pass-through | Multiplexes HTTP/2 & HTTP/3 pools |
| Routing intelligence | Health checks + weighted round-robin | Canary splits, rate limits, retries |

## Connection Handshake Budget

With TCP + TLS 1.2, establishing a fresh connection costs **3 round trips** ($1\text{ RTT TCP} + 2\text{ RTT TLS}$). Upgrading to **TLS 1.3** drops TLS negotiation to $1\text{ RTT}$ (or $0\text{ RTT}$ with session resumption), and **HTTP/3 (QUIC)** removes TCP head-of-line blocking on lossy mobile links.

> [!NOTE]
> Always keep persistent HTTP/2 or gRPC connection pools between your L7 proxy and internal backend services so internal RPCs pay $0$ handshake overhead.
');
INSERT OR IGNORE INTO book_chapters (book_slug, slug, title, part, chapter_order, excerpt, status, created_at, updated_at, reading_time, badges_json, content) VALUES ('system-design-field-guide', '02-caching-strategies-and-redis', 'Caching Strategies, Cache Stampede & Redis Topologies', 'Part II: Data & Scale', 2, 'Cache-aside vs write-through, protecting hot keys with singleflight coalescing, and consistent hashing across Redis shards.', 'published', '2026-11-13T09:10:00.000Z', '2026-11-13T09:10:00.000Z', 1, '["Diagram","Math","Code"]', 'Caching turns millisecond disk queries into sub-millisecond memory reads, yet poorly designed invalidation or expiration storms can take down the exact database the cache was meant to protect.

## Cache-Aside with Singleflight Protection

When a popular key expires at peak traffic, 500 concurrent requests can simultaneously miss the cache and hammer the primary database — a **thundering herd / cache stampede**. Coalescing concurrent misses per key (`singleflight`) ensures only one backend worker queries the database.

```mermaid
flowchart TD
    Req[Read Key K] --> Redis{Redis Hit?}
    Redis -- Hit --> Return[Return Value < 1ms]
    Redis -- Miss --> SF{In-Flight Fetch Exists for K?}
    SF -- Yes --> Wait[Await Shared Promise]
    SF -- No --> DB[(Query Database Once)]
    DB --> Set[SET K with Jittered TTL]
    Set --> Wait
    Wait --> Return
```

## Calculating Safe Jittered TTL

Adding random jitter prevents thousands of keys inserted during a batch backfill from expiring at the exact same second:

$$
\text{TTL}_{\text{effective}} = \text{TTL}_{\text{base}} + \text{Uniform}(0, 0.2 \cdot \text{TTL}_{\text{base}})
$$

> [!TIP]
> For read-heavy endpoints where stale data for a few seconds is acceptable, combine **stale-while-revalidate** with background refresh so users never experience cache-miss latency spikes.
');
INSERT OR IGNORE INTO book_chapters (book_slug, slug, title, part, chapter_order, excerpt, status, created_at, updated_at, reading_time, badges_json, content) VALUES ('system-design-field-guide', '03-database-sharding-and-replication', 'Database Sharding, Consistent Hashing & Replication Lag', 'Part II: Data & Scale', 3, 'Scaling beyond a single primary node using read replicas, consistent hashing rings, and cross-shard trade-offs.', 'published', '2026-11-14T09:10:00.000Z', '2026-11-14T09:10:00.000Z', 2, '["Diagram","Code"]', 'Before sharding a relational database, exhaust vertical scaling, query tuning, connection pooling, caching, and read replicas. Once write throughput or dataset size exceeds a single primary node, horizontal partitioning (**sharding**) becomes necessary.

## Primary-Replica Replication & Read-Your-Writes

```mermaid
flowchart LR
    App[Application] -->|Writes + Critical Reads| Primary[(Primary DB)]
    Primary -->|Async WAL Stream| R1[(Read Replica 1)]
    Primary -->|Async WAL Stream| R2[(Read Replica 2)]
    App -->|Analytical / Feed Reads| R1
    App -->|Analytical / Feed Reads| R2
```

Because WAL streaming is asynchronous, a user who updates their profile and immediately refreshes may hit a lagging replica and see stale state. Route reads for the actor''s own recent writes (for ~5 seconds) back to the primary or attach an LSN/watermark token.

## Consistent Hashing for Shard Placement

Naive `hash(key) % N` sharding forces nearly 100% of keys to move whenever $N$ changes. **Consistent hashing** places both shards (via virtual nodes $v$) and keys onto a ring $[0, 2^{32}-1]$, moving only $\approx \frac{1}{N}$ of keys when adding a new shard.

```sql
-- Example shard key design: co-locate tenant data on the same shard
CREATE TABLE orders (
    tenant_id   UUID NOT NULL,
    order_id    UUID NOT NULL,
    total_cents BIGINT NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, order_id)
);
```

> [!CAUTION]
> Cross-shard JOINs and distributed two-phase commits (`2PC`) destroy tail latency. Design your shard key (`tenant_id`, `user_id`, or `workspace_id`) so 99% of transactional queries stay inside a single shard.
');

INSERT OR IGNORE INTO media_items (rel_path, filename, url, type, size, created_at, title, category, description) VALUES ('images/system-architecture-sample.svg', 'system-architecture-sample.svg', '/media/images/system-architecture-sample.svg', 'image', 3615, '2026-12-04T06:19:03.064Z', 'system-architecture-sample', NULL, NULL);
INSERT OR IGNORE INTO media_items (rel_path, filename, url, type, size, created_at, title, category, description) VALUES ('documents/martin-kleppmann-designing-data-intensive-applications-oreilly-media-2017-mx8p6ivy.pdf', 'martin-kleppmann-designing-data-intensive-applications-oreilly-media-2017-mx8p6ivy.pdf', '/media/documents/martin-kleppmann-designing-data-intensive-applications-oreilly-media-2017-mx8p6ivy.pdf', 'pdf', 4377248, '2026-12-04T08:04:11.427Z', 'martin-kleppmann-designing-data-intensive-applications-oreilly-media-2017-mx8p6ivy', NULL, NULL);
INSERT OR IGNORE INTO media_items (rel_path, filename, url, type, size, created_at, title, category, description) VALUES ('documents/nation2014whatyouneedtoknowtolearnaforeignlanguage-1-mx8zra8z.pdf', 'nation2014whatyouneedtoknowtolearnaforeignlanguage-1-mx8zra8z.pdf', '/media/documents/nation2014whatyouneedtoknowtolearnaforeignlanguage-1-mx8zra8z.pdf', 'pdf', 1001782, '2026-12-04T13:00:16.164Z', 'What do you need to know to learn a foreign language?', 'backend', NULL);
INSERT OR IGNORE INTO media_items (rel_path, filename, url, type, size, created_at, title, category, description) VALUES ('documents/systems-architecture-cheat-sheet.pdf', 'systems-architecture-cheat-sheet.pdf', '/media/documents/systems-architecture-cheat-sheet.pdf', 'pdf', 5114, '2026-12-04T15:10:00.000Z', 'Systems Architecture Quick Reference (4-Page Edition)', 'system-design', 'Concise 4-chapter technical reference covering scaling, Redis caching, PostgreSQL MVCC, Kafka/RabbitMQ, Outbox, and Saga patterns.');

INSERT OR IGNORE INTO radar_state (id, config_json, updated_at) VALUES ('default', '{
  "enabled": true,
  "intervalMinutes": 360,
  "autoPublish": true,
  "maxPostsPerRun": 5,
  "topics": [
    "backend",
    "frontend",
    "devops",
    "network",
    "infra",
    "ai",
    "java",
    "database",
    "data-structures",
    "algorithms",
    "system-design"
  ],
  "sources": [
    {
      "id": "cloudflare-blog",
      "name": "Cloudflare Blog",
      "type": "rss",
      "url": "https://blog.cloudflare.com/rss/",
      "defaultCategory": "network",
      "enabled": true,
      "maxItems": 4
    },
    {
      "id": "netflix-techblog",
      "name": "Netflix TechBlog",
      "type": "rss",
      "url": "https://netflixtechblog.com/feed",
      "defaultCategory": "system-design",
      "enabled": true,
      "maxItems": 4
    },
    {
      "id": "aws-architecture",
      "name": "AWS Architecture Blog",
      "type": "rss",
      "url": "https://aws.amazon.com/blogs/architecture/feed/",
      "defaultCategory": "infra",
      "enabled": true,
      "maxItems": 4
    },
    {
      "id": "spring-blog",
      "name": "Spring Engineering Blog",
      "type": "rss",
      "url": "https://spring.io/blog.atom",
      "defaultCategory": "java",
      "enabled": true,
      "maxItems": 4
    },
    {
      "id": "martin-fowler",
      "name": "Martin Fowler",
      "type": "rss",
      "url": "https://martinfowler.com/feed.atom",
      "defaultCategory": "backend",
      "enabled": true,
      "maxItems": 4
    },
    {
      "id": "kubernetes-blog",
      "name": "Kubernetes Blog",
      "type": "rss",
      "url": "https://kubernetes.io/feed.xml",
      "defaultCategory": "devops",
      "enabled": true,
      "maxItems": 4
    },
    {
      "id": "huggingface-blog",
      "name": "Hugging Face Blog",
      "type": "rss",
      "url": "https://huggingface.co/blog/feed.xml",
      "defaultCategory": "ai",
      "enabled": true,
      "maxItems": 4
    },
    {
      "id": "web-dev-blog",
      "name": "web.dev Engineering",
      "type": "rss",
      "url": "https://web.dev/static/blog/feed.xml",
      "defaultCategory": "frontend",
      "enabled": true,
      "maxItems": 4
    },
    {
      "id": "devto-database",
      "name": "Dev.to · Database",
      "type": "devto",
      "url": "https://dev.to/api/articles?tag=database&top=7&per_page=6",
      "defaultCategory": "database",
      "enabled": true,
      "maxItems": 4
    },
    {
      "id": "devto-algorithms",
      "name": "Dev.to · Algorithms & DS",
      "type": "devto",
      "url": "https://dev.to/api/articles?tag=algorithms&top=7&per_page=6",
      "defaultCategory": "algorithms",
      "enabled": true,
      "maxItems": 4
    },
    {
      "id": "hn-engineering",
      "name": "Hacker News · Systems",
      "type": "hn",
      "url": "https://hn.algolia.com/api/v1/search_by_date?query=distributed+systems+database+architecture&tags=story&numericFilters=points>40&hitsPerPage=8",
      "defaultCategory": "system-design",
      "enabled": true,
      "maxItems": 4
    }
  ],
  "seenUrls": [
    "https://blog.cloudflare.com/project-quantum-leap",
    "https://netflixtechblog.com/how-netflix-turns-low-fidelity-media-into-production-grade-hdr-with-glownet-a13b8b1ae8da?source=rss----2615bd06b42e---4",
    "https://aws.amazon.com/blogs/architecture/how-bee-implemented-zero-operator-access-for-personal-ai-on-aws",
    "https://spring.io/blog/2026/12/03/a-bootiful-podcast-vaadin",
    "https://martinfowler.com/fragments/2026-11-20.html",
    "https://kubernetes.io/blog/2026/12/01/using-psi-to-diagnose-kubernetes-resource-contention",
    "https://huggingface.co/blog/qwen4",
    "https://web.dev/blog/web-platform-09-2026?hl=en",
    "https://dev.to/alexgeorgiev17/i-killed-a-sqlite-writer-mid-commit-to-see-what-would-survive-b38",
    "https://dev.to/caelum_63008e24a76d670305/always-solvable-puzzle-levels-generate-the-solution-first-3cek",
    "https://github.com/antflydb/antfly",
    "https://blog.cloudflare.com/varlock-joins-cloudflare",
    "https://netflixtechblog.com/engineering-ai-discover-e244944cdc38?source=rss----2615bd06b42e---4",
    "https://aws.amazon.com/blogs/architecture/ai-coding-agents-on-amazon-ec2-mac-how-cognition-scales-devin-for-macos",
    "https://spring.io/blog/2026/12/03/spring-ai-agent-announcement",
    "https://martinfowler.com/articles/data-contracts.html",
    "https://kubernetes.io/blog/2026/11/23/kubernetes-v1-38-sneak-peek",
    "https://huggingface.co/blog/allenai/molmo3",
    "https://web.dev/blog/baseline-digest-aug-2026?hl=en",
    "https://dev.to/frosnerd/the-evolution-of-etcd-storage-a-distributed-etc-in-ram-v01-v04-3d3o",
    "https://dev.to/kaiyilu/solving-multi-color-nonograms-in-olxk-forward-backward-dp-zero-gap-color-rules-1-ply-53e5",
    "https://github.com/whispem/minikv",
    "https://spring.io/blog/2026/12/04/vault-managed-secrets-revisited",
    "https://huggingface.co/blog/MultiverseComputingCAI/ash-a-compact-robot-model",
    "https://dev.to/codenewbie/has-an-ai-agent-ever-deleted-your-data-tell-us-what-happened-4j9a",
    "https://dev.to/remdore/what-sqlite-does-when-two-processes-write-at-once-59m0",
    "https://martinfowler.com/fragments/2026-12-05.html",
    "https://dev.to/alexgeorgiev17/what-happens-to-mongodb-writes-when-the-primary-dies-4c9g",
    "https://dev.to/zack_building/how-i-built-zero-dependency-browser-solvers-for-all-6-wow-talebound-puzzles-4goi",
    "https://netflixtechblog.com/to-catch-an-uplift-measuring-the-impact-of-ads-on-netflix-b5f3e838b56d?source=rss----2615bd06b42e---4",
    "https://aws.amazon.com/blogs/architecture/how-ibm-automated-iam-access-key-governance-at-enterprise-scale",
    "https://spring.io/blog/2026/12/08/this-week-in-spring-december-8th-2026",
    "https://huggingface.co/blog/harness-adapters-for-all",
    "https://aws.amazon.com/blogs/architecture/how-bajaj-general-insurance-achieved-sub-second-log-search-with-amazon-opensearch-service",
    "https://huggingface.co/blog/ssh-post-quantum",
    "https://dev.to/aj0070/autocomplete-is-fast-because-the-hard-work-happened-yesterday-55me",
    "https://spring.io/blog/2026/12/07/spring-office-hours-podcast-S5E32",
    "https://spring.io/blog/2026/12/08/fullstack-rendering-with-spring-and-compose-html",
    "https://blog.cloudflare.com/ai-discovery",
    "https://huggingface.co/blog/allenai/specter3",
    "https://kubernetes.io/blog/2026/12/08/kueue-karpenter-capacitybuffers"
  ],
  "lastRunAt": "2026-12-09T05:09:50.605Z",
  "nextRunAt": "2026-12-09T11:09:50.605Z",
  "history": [
    {
      "id": "run-1796792990605",
      "startedAt": "2026-12-09T04:53:08.943Z",
      "finishedAt": "2026-12-09T05:09:50.605Z",
      "trigger": "interval",
      "fetchedCount": 38,
      "addedCount": 1,
      "skippedCount": 19,
      "errors": [
        "Martin Fowler: The operation was aborted due to timeout"
      ],
      "addedSlugs": [
        "kueue-now-works-with-karpenter-capacity-aware-admission-with-capacitybuffers"
      ]
    },
    {
      "id": "run-1796768981478",
      "startedAt": "2026-12-08T22:29:39.335Z",
      "finishedAt": "2026-12-08T22:29:41.478Z",
      "trigger": "interval",
      "fetchedCount": 42,
      "addedCount": 2,
      "skippedCount": 20,
      "errors": [],
      "addedSlugs": [
        "making-sites-using-cloudflare-easier-to-find",
        "specter3-embeddings-for-scientific-search-and-patent-retrieval"
      ]
    },
    {
      "id": "run-1796742867403",
      "startedAt": "2026-12-08T15:14:25.624Z",
      "finishedAt": "2026-12-08T15:14:27.403Z",
      "trigger": "interval",
      "fetchedCount": 42,
      "addedCount": 1,
      "skippedCount": 21,
      "errors": [],
      "addedSlugs": [
        "fullstack-rendering-with-spring-and-compose-html"
      ]
    },
    {
      "id": "run-1796720967539",
      "startedAt": "2026-12-08T09:09:25.571Z",
      "finishedAt": "2026-12-08T09:09:27.539Z",
      "trigger": "interval",
      "fetchedCount": 42,
      "addedCount": 3,
      "skippedCount": 19,
      "errors": [],
      "addedSlugs": [
        "post-quantum-ssh-on-the-hub",
        "autocomplete-is-fast-because-the-hard-work-happened-yesterday",
        "spring-office-hours-podcast-s5e32-discover-spring-ai-agent-with-sebastien-deleuze"
      ]
    },
    {
      "id": "run-1796699250691",
      "startedAt": "2026-12-08T03:07:28.779Z",
      "finishedAt": "2026-12-08T03:07:30.691Z",
      "trigger": "interval",
      "fetchedCount": 42,
      "addedCount": 5,
      "skippedCount": 9,
      "errors": [],
      "addedSlugs": [
        "to-catch-an-uplift-measuring-the-impact-of-ads-on-netflix",
        "how-ibm-automated-iam-access-key-governance-at-enterprise-scale",
        "this-week-in-spring-december-8th-2026",
        "harness-adapters-for-all-now",
        "how-bajaj-general-insurance-achieved-sub-second-log-search-with-amazon-opensearch-service"
      ]
    },
    {
      "id": "run-1796677556302",
      "startedAt": "2026-12-07T20:48:40.067Z",
      "finishedAt": "2026-12-07T21:05:56.302Z",
      "trigger": "interval",
      "fetchedCount": 0,
      "addedCount": 0,
      "skippedCount": 0,
      "errors": [
        "Cloudflare Blog: The operation was aborted due to timeout",
        "Netflix TechBlog: The operation was aborted due to timeout",
        "AWS Architecture Blog: The operation was aborted due to timeout",
        "Spring Engineering Blog: The operation was aborted due to timeout",
        "Martin Fowler: The operation was aborted due to timeout",
        "Kubernetes Blog: The operation was aborted due to timeout",
        "Hugging Face Blog: The operation was aborted due to timeout",
        "web.dev Engineering: The operation was aborted due to timeout",
        "Dev.to · Database: The operation was aborted due to timeout",
        "Dev.to · Algorithms & DS: The operation was aborted due to timeout",
        "Hacker News · Systems: The operation was aborted due to timeout"
      ],
      "addedSlugs": []
    },
    {
      "id": "run-1796652894230",
      "startedAt": "2026-12-07T14:14:52.469Z",
      "finishedAt": "2026-12-07T14:14:54.230Z",
      "trigger": "interval",
      "fetchedCount": 42,
      "addedCount": 0,
      "skippedCount": 22,
      "errors": [],
      "addedSlugs": []
    },
    {
      "id": "run-1796631040515",
      "startedAt": "2026-12-07T08:10:38.565Z",
      "finishedAt": "2026-12-07T08:10:40.515Z",
      "trigger": "interval",
      "fetchedCount": 42,
      "addedCount": 0,
      "skippedCount": 22,
      "errors": [],
      "addedSlugs": []
    },
    {
      "id": "run-1796609143174",
      "startedAt": "2026-12-07T02:05:41.403Z",
      "finishedAt": "2026-12-07T02:05:43.174Z",
      "trigger": "interval",
      "fetchedCount": 42,
      "addedCount": 1,
      "skippedCount": 21,
      "errors": [],
      "addedSlugs": [
        "how-i-built-zero-dependency-browser-solvers-for-all-6-wow-talebound-puzzles"
      ]
    },
    {
      "id": "run-1796584908953",
      "startedAt": "2026-12-06T19:05:01.733Z",
      "finishedAt": "2026-12-06T19:21:48.953Z",
      "trigger": "interval",
      "fetchedCount": 0,
      "addedCount": 0,
      "skippedCount": 0,
      "errors": [
        "Cloudflare Blog: The operation was aborted due to timeout",
        "Netflix TechBlog: The operation was aborted due to timeout",
        "AWS Architecture Blog: The operation was aborted due to timeout",
        "Spring Engineering Blog: The operation was aborted due to timeout",
        "Martin Fowler: The operation was aborted due to timeout",
        "Kubernetes Blog: The operation was aborted due to timeout",
        "Hugging Face Blog: The operation was aborted due to timeout",
        "web.dev Engineering: The operation was aborted due to timeout",
        "Dev.to · Database: The operation was aborted due to timeout",
        "Dev.to · Algorithms & DS: The operation was aborted due to timeout",
        "Hacker News · Systems: The operation was aborted due to timeout"
      ],
      "addedSlugs": []
    },
    {
      "id": "run-1796561007045",
      "startedAt": "2026-12-06T12:43:24.494Z",
      "finishedAt": "2026-12-06T12:43:27.045Z",
      "trigger": "interval",
      "fetchedCount": 42,
      "addedCount": 0,
      "skippedCount": 22,
      "errors": [],
      "addedSlugs": []
    },
    {
      "id": "run-1796539106274",
      "startedAt": "2026-12-06T06:38:24.322Z",
      "finishedAt": "2026-12-06T06:38:26.274Z",
      "trigger": "interval",
      "fetchedCount": 42,
      "addedCount": 0,
      "skippedCount": 22,
      "errors": [],
      "addedSlugs": []
    },
    {
      "id": "run-1796517205863",
      "startedAt": "2026-12-06T00:33:24.061Z",
      "finishedAt": "2026-12-06T00:33:25.863Z",
      "trigger": "interval",
      "fetchedCount": 42,
      "addedCount": 0,
      "skippedCount": 22,
      "errors": [],
      "addedSlugs": []
    },
    {
      "id": "run-1796495305914",
      "startedAt": "2026-12-05T18:28:23.869Z",
      "finishedAt": "2026-12-05T18:28:25.914Z",
      "trigger": "interval",
      "fetchedCount": 42,
      "addedCount": 2,
      "skippedCount": 20,
      "errors": [],
      "addedSlugs": [
        "fragments-december-5",
        "what-happens-to-mongodb-writes-when-the-primary-dies"
      ]
    },
    {
      "id": "run-1796473653240",
      "startedAt": "2026-12-05T12:27:31.175Z",
      "finishedAt": "2026-12-05T12:27:33.240Z",
      "trigger": "interval",
      "fetchedCount": 42,
      "addedCount": 1,
      "skippedCount": 21,
      "errors": [],
      "addedSlugs": [
        "what-sqlite-does-when-two-processes-write-at-once"
      ]
    },
    {
      "id": "run-1796451877850",
      "startedAt": "2026-12-05T06:24:36.010Z",
      "finishedAt": "2026-12-05T06:24:37.850Z",
      "trigger": "interval",
      "fetchedCount": 42,
      "addedCount": 0,
      "skippedCount": 22,
      "errors": [],
      "addedSlugs": []
    },
    {
      "id": "run-1796429978026",
      "startedAt": "2026-12-05T00:19:35.814Z",
      "finishedAt": "2026-12-05T00:19:38.026Z",
      "trigger": "interval",
      "fetchedCount": 42,
      "addedCount": 0,
      "skippedCount": 22,
      "errors": [],
      "addedSlugs": []
    },
    {
      "id": "run-1796408077512",
      "startedAt": "2026-12-04T18:14:35.514Z",
      "finishedAt": "2026-12-04T18:14:37.512Z",
      "trigger": "interval",
      "fetchedCount": 42,
      "addedCount": 3,
      "skippedCount": 19,
      "errors": [],
      "addedSlugs": [
        "managed-secrets-with-spring-vault-revisited",
        "ash-a-leading-physical-ai-model-built-for-the-edge",
        "has-an-ai-agent-ever-deleted-your-data-tell-us-what-happened"
      ]
    },
    {
      "id": "run-1796386305756",
      "startedAt": "2026-12-04T12:11:41.368Z",
      "finishedAt": "2026-12-04T12:11:45.756Z",
      "trigger": "manual",
      "fetchedCount": 42,
      "addedCount": 2,
      "skippedCount": 20,
      "errors": [],
      "addedSlugs": [
        "solving-multi-color-nonograms-in-ol-k-forward-backward-dp-zero-gap-color-rules-1-ply-lookahead-in-typescript",
        "show-hn-minikv-distributed-key-value-and-object-store-in-rust-raft-s3-api"
      ]
    },
    {
      "id": "run-1796376743191",
      "startedAt": "2026-12-04T09:32:21.411Z",
      "finishedAt": "2026-12-04T09:32:23.191Z",
      "trigger": "manual",
      "fetchedCount": 42,
      "addedCount": 5,
      "skippedCount": 15,
      "errors": [],
      "addedSlugs": [
        "data-contracts",
        "kubernetes-v138-sneak-peek",
        "molmo-3-bringing-3d-understanding-and-grounding-to-an-open-vision-language-model",
        "august-2026-baseline-monthly-digest",
        "the-evolution-of-etcd-storage-a-distributed-etc-in-ram-v01-v04"
      ]
    }
  ]
}', '2026-12-13T11:31:40.846Z');

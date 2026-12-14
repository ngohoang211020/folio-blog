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

INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('a-bootiful-podcast-vaadins-leif-astrand-and-marcus-hellberg', 'A Bootiful Podcast: Vaadin''s Leif Åstrand and Marcus Hellberg', 'Hi, Spring fans! At Vaadin Create 2026 in Barcelona, this episode captures a fast-paced, highly energized conversation with Vaadin''s Leif Åstrand and Marcus Hellberg about the futu', 'java', '["radar"]', NULL, 'published', '2026-12-04T08:37:55.749Z', '2026-12-04T08:37:55.749Z', 2, '[]', 0, NULL, NULL, 'en', NULL, 'https://spring.io/blog/2026/12/03/a-bootiful-podcast-vaadin', 'Spring Engineering Blog', 1, '> [!NOTE]
> **Source:** [Spring Engineering Blog](https://spring.io/blog/2026/12/03/a-bootiful-podcast-vaadin) · **Topic:** `Java` · **Published:** Dec 3, 2026 · **Author:** joshlong

## Overview

Hi, Spring fans! This episode was recorded at Vaadin Create 2026 in Barcelona. It is a fast, high-energy talk with Vaadin''s Leif Åstrand and Marcus Hellberg. The topic is the future of software development in the age of AI.

The talk starts on the conference floor and ends at the airport gate. Along the way, it covers the biggest shifts happening right now. AI agents write code and fix bugs. They even work with the team through Slack, like new teammates.

The guests explain their "software factory" approach. It is changing how Vaadin builds products. Bots reproduce issues and open pull requests. Sometimes they ship fixes in under an hour.

They also look at how AI changes more than how we build software. It changes what users expect software to do. More and more, agents become the main users of applications. The talk also goes into Vaadin''s new stateless architecture, and more (the source summary is cut off at this point).

## Key Metadata

- **Focus Area:** Java
- **Detected Tags:** `Java`
- **Origin Link:** [Read full article on Spring Engineering Blog](https://spring.io/blog/2026/12/03/a-bootiful-podcast-vaadin)

## Personal Study Notes

_Write down your key architecture lessons and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ai-coding-agents-on-amazon-ec2-mac-how-cognition-scales-devin-for-macos', 'AI coding agents on Amazon EC2 Mac: How Cognition scales Devin for macOS', 'Cognition gave its AI software engineer, Devin, a cloud Mac. Each Devin session gets a fresh macOS VM on Amazon EC2 Mac bare metal hosts, so Devin can build, run, and test iOS and', 'infra', '["radar","advanced (300)","amazon ec2 mac instances","compute","customer solutions"]', NULL, 'published', '2026-12-04T08:39:41.093Z', '2026-12-04T08:39:41.093Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://aws.amazon.com/blogs/architecture/ai-coding-agents-on-amazon-ec2-mac-how-cognition-scales-devin-for-macos/', 'AWS Architecture Blog', 1, '> [!NOTE]
> **Source:** [AWS Architecture Blog](https://aws.amazon.com/blogs/architecture/ai-coding-agents-on-amazon-ec2-mac-how-cognition-scales-devin-for-macos/) · **Topic:** `Infra` · **Published:** Nov 20, 2026 · **Author:** Adam Hesch

## Overview

Cognition makes Devin, an AI software engineer. They gave Devin its own Mac in the cloud. Each Devin session gets a fresh macOS VM (virtual machine). These VMs run on Amazon EC2 Mac bare metal hosts. This lets Devin build, run, and test iOS and macOS apps.

The article shows how Cognition built this setup. It uses four main pieces: disk snapshots, a network gateway that runs in user space, prepared guest images, and control through the macOS accessibility features.

## Key Metadata

- **Focus Area:** Infra
- **Detected Tags:** `advanced (300)`, `amazon ec2 mac instances`, `compute`, `customer solutions`
- **Origin Link:** [Read full article on AWS Architecture Blog](https://aws.amazon.com/blogs/architecture/ai-coding-agents-on-amazon-ec2-mac-how-cognition-scales-devin-for-macos/)

## Personal Study Notes

_Write down your key architecture lessons and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ai-part-1-ml-foundations-embeddings-gradient-descent', 'Practical AI & LLM Engineering (Part 1): ML Foundations, Embeddings & Cosine Similarity', 'Core ML ideas from the Google ML Crash Course: lowering loss, the bias-variance trade-off, dense vector embeddings, and cosine similarity search.', 'ai', '["machine-learning","embeddings","cosine-similarity","vectors"]', NULL, 'published', '2026-12-03T09:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Math","Code"]', 0, 'Practical AI & LLM Engineering', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Machine learning lowers a loss with gradient descent. At the same time, you balance **bias** (underfitting) against **variance** (overfitting). **Embeddings** turn meaning into dense vectors, and we compare them with **cosine similarity**.

## Supervised Learning & Bias-Variance

- **Loss & Gradient Descent**: A model makes an objective (the loss) as small as possible, like Cross-Entropy for classification or MSE for regression. It moves the weights a small step against the gradient ($\theta \leftarrow \theta - \eta \nabla L(\theta)$).
- **Overfitting vs Underfitting**: Say training accuracy is high but validation accuracy is poor. That is **high variance (overfitting)**. You fix it with more data, regularization, or dropout. Now say accuracy is poor on both. That is **high bias (underfitting)**. You fix it with more model capacity or better features.

```mermaid
flowchart LR
    Text["Text Chunk: ''Java Virtual Threads''"] --> Emb["Embedding Model"]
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
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ai-part-2-transformers-tokenization-attention-llms', 'Practical AI & LLM Engineering (Part 2): Tokenization, Transformers & LLM Inference', 'How BPE tokenization splits text, why Encoder vs Decoder Transformers differ, and how temperature, top-p, and KV-cache control LLM generation.', 'ai', '["transformers","llm","tokenization","attention"]', NULL, 'published', '2026-12-03T09:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Practical AI & LLM Engineering', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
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
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ai-part-3-production-rag-chunking-hybrid-search-reranking', 'Practical AI & LLM Engineering (Part 3): Production RAG (Chunking, Hybrid Search & Reranking)', 'Building accurate Retrieval-Augmented Generation: recursive chunking, pgvector/HNSW indexing, hybrid BM25 + vector search, and cross-encoder reranking.', 'ai', '["rag","vector-search","pgvector","reranking"]', NULL, 'published', '2026-12-03T09:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Practical AI & LLM Engineering', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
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
CREATE INDEX idx_chunks_fts  ON doc_chunks USING gin (to_tsvector(''english'', content));
```

## Key Pitfalls & Takeaways

- **Enforce Tenant ACLs *inside* retrieval queries** (`WHERE tenant_id = $1`). Never filter after generation. By then, the model has already seen data that the user should not see.

## Recommended Sources

- [Google Cloud — Grounding & RAG Architectures](https://cloud.google.com/use-cases/retrieval-augmented-generation)
- [Hugging Face — Advanced RAG & Reranking Cookbooks](https://huggingface.co/learn/cookbook/index)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ai-part-4-ai-agents-tool-calling-evals-serving', 'Practical AI & LLM Engineering (Part 4): AI Agents, Tool Calling, Evals & Serving', 'Engineering reliable AI agents (ReAct loop & structured tools), evaluating non-deterministic outputs (RAG Triad & LLM-as-a-Judge), and vLLM/quantization.', 'ai', '["ai-agents","tool-calling","llm-evals","vllm"]', NULL, 'published', '2026-12-03T09:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Practical AI & LLM Engineering', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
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
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('algo-part-1-complexity-sorting-binary-search-sliding-window', 'Algorithms & LeetCode Patterns (Part 1): Big-O, Sorting, Binary Search & Sliding Window', 'Asymptotic complexity rules, MergeSort vs QuickSort vs TimSort, Binary Search on Answer, and O(n) variable Sliding Window patterns.', 'algorithms', '["big-o","sorting","binary-search","sliding-window","leetcode"]', NULL, 'published', '2026-12-03T02:00:00.000Z', '2026-12-04T13:30:00.000Z', 3, '["Diagram","Code"]', 0, 'Algorithms & LeetCode Patterns', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Learn Big-O bounds well, so you can pick the right algorithm before you write code. Binary Search cuts a monotonic search space in half each step, so it runs in $O(\log n)$. Sliding Window turns nested subarray loops into a single $O(n)$ pass.

## Big-O, Sorting & Two Essential $O(\log n)$ / $O(n)$ Patterns

- **Sorting Trade-offs**:
  - **MergeSort** always runs in $O(n \log n)$, even in the worst case. It is also stable. The cost is $O(n)$ extra space.
  - **QuickSort** runs in $O(n \log n)$ on average and sorts in place. Without a random pivot, its worst case is $O(n^2)$.
  - Java''s `Arrays.sort(Object[])` uses **TimSort**. It is a mix of Merge sort and Insertion sort, tuned for real-world data that is often partly sorted.
- **Binary Search on Answer**: Say you have a check `canComplete(mid)` that is monotonic (`false, false, true, true`). Then you can binary search over the answer range `[low, high]`. This works even when there is no sorted array at all!
- **Sliding Window**: Move `right` forward to add elements. Move `left` forward to shrink the window while it breaks a rule.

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

- **Pitfall:** `(lo + hi) / 2` can overflow a 32-bit `int` when both values are large. So always write `lo + (hi - lo) / 2`.
- **LeetCode / NeetCode Classics to practice:** *Binary Search*, *Koko Eating Bananas*, *Search in Rotated Sorted Array*, *Best Time to Buy and Sell Stock*, *Longest Repeating Character Replacement*, *Minimum Window Substring*.

## Recommended Sources

- [GeeksforGeeks — Searching & Sorting Algorithms](https://www.geeksforgeeks.org/sorting-algorithms/)
- [LeetCode — Binary Search & Sliding Window Study Plans](https://leetcode.com/studyplan/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('algo-part-2-two-pointers-recursion-backtracking-greedy', 'Algorithms & LeetCode Patterns (Part 2): Two Pointers, Backtracking & Greedy', 'Sorted two-pointer convergence, recursion decision trees with pruning (Backtracking), and greedy local-choice proofs for interviews.', 'algorithms', '["two-pointers","backtracking","greedy","recursion","leetcode"]', NULL, 'published', '2026-12-03T02:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Algorithms & LeetCode Patterns', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Two Pointers lets you skip the extra hash map memory when the input is sorted. Backtracking walks a decision tree in a clean way (`choose -> explore -> unchoose`). Greedy works only when the best local choice also keeps the global answer optimal.

## Pattern Intuition

- **Two Pointers**: You put the pointers at opposite ends (`left = 0, right = n - 1`). Or you move them in the same direction (`slow`, `fast`). Either way, you remove an inner loop. For example, `3Sum` drops from $O(n^3)$ to $O(n^2)$.
- **Backtracking**: This is DFS over a space of choices. You prune invalid branches early. The cost is usually exponential: $O(2^n)$ for subsets and $O(n!)$ for permutations.
- **Greedy**: You pick the best step right now, and you never go back. Always check the **greedy choice property** first. Sometimes a greedy step traps you. Take Coin Change with coins `[1, 3, 4]` and target `6`. Greedy picks `4 + 1 + 1` (3 coins), but `3 + 3` needs only 2. In that case, you need **Dynamic Programming** instead!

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

- **Pitfall:** Don''t write `out.add(path)`. Write `out.add(new ArrayList<>(path))`. The first one saves a reference to the same mutable list. As you backtrack, that list changes, and in the end it is empty!
- **LeetCode / NeetCode Classics to practice:** *3Sum*, *Container With Most Water*, *Subsets*, *Combination Sum*, *Permutations*, *N-Queens*, *Maximum Subarray (Kadane''s)*, *Jump Game*, *Merge Intervals*.

## Recommended Sources

- [GeeksforGeeks — Backtracking & Greedy Algorithms](https://www.geeksforgeeks.org/backtracking-algorithms/)
- [LeetCode — Backtracking Tag](https://leetcode.com/tag/backtracking/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('algo-part-3-graph-algorithms-bfs-dfs-toposort-dijkstra-mst', 'Algorithms & LeetCode Patterns (Part 3): Graph BFS, DFS, Topo Sort, Dijkstra & MST', 'Unweighted shortest paths with BFS, grid DFS, Kahn''s topological sort for DAG dependencies, Dijkstra for weighted paths, and Kruskal''s MST.', 'algorithms', '["graph-algorithms","bfs","dfs","dijkstra","topological-sort","leetcode"]', NULL, 'published', '2026-12-03T02:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Algorithms & LeetCode Patterns', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Use BFS for shortest paths when edges have no weights. Use DFS for connectivity and cycle checks. Use Kahn''s algorithm to schedule tasks in a DAG. Use Dijkstra ($O((V+E)\log V)$) when edge weights are zero or positive.

## Selecting the Right Graph Algorithm

Here is a quick guide. Find your goal on the left, then read across.

| Problem Goal | Algorithm | Complexity | Core Condition |
| :--- | :--- | :--- | :--- |
| **Connected components / Grid islands** | DFS or BFS | $O(V + E)$ | In BFS, mark a node `visited` when you **enqueue** it |
| **Shortest path (unweighted)** | BFS | $O(V + E)$ | Going level by level gives you the fewest hops |
| **Dependency order (DAG)** | Kahn''s Topological Sort | $O(V + E)$ | Add nodes with `inDegree == 0` to the queue; it also finds cycles |
| **Shortest path (weighted >= 0)** | Dijkstra (Min-Heap) | $O((V + E)\log V)$ | **Breaks with negative edges** (use Bellman-Ford there) |
| **Minimum Spanning Tree (MST)** | Kruskal''s (Sort + DSU) | $O(E \log E)$ | Connects all nodes with the smallest total edge weight |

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

- **Pitfall:** In BFS, mark a node visited when you *enqueue* it, not when you *pop* it. If you wait until pop, the same node goes into the queue many times. On big inputs, this gives you Time Limit Exceeded (TLE).
- **LeetCode / NeetCode Classics to practice:** *Number of Islands*, *Rotting Oranges*, *Course Schedule I & II*, *Word Ladder*, *Network Delay Time*, *Min Cost to Connect All Points*.

## Recommended Sources

- [GeeksforGeeks — Graph Algorithms](https://www.geeksforgeeks.org/graph-data-structure-and-algorithms/)
- [LeetCode — Graph Patterns](https://leetcode.com/tag/topological-sort/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('algo-part-4-dynamic-programming-patterns', 'Algorithms & LeetCode Patterns (Part 4): Dynamic Programming (1D, 2D, Knapsack & LCS)', 'From recursive memoization to bottom-up tabulation: mastering 1D DP, 0/1 vs Unbounded Knapsack, Longest Common Subsequence, and LIS.', 'algorithms', '["dynamic-programming","knapsack","memoization","leetcode"]', NULL, 'published', '2026-12-03T02:30:00.000Z', '2026-12-04T13:30:00.000Z', 3, '["Diagram","Code"]', 0, 'Algorithms & LeetCode Patterns', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** You can use Dynamic Programming when a problem has **overlapping subproblems** and **optimal substructure**. Before you write a single loop, define three things: the state `dp[...]`, the recurrence (how one state builds on others), and the base cases.

## Top-Down Memoization vs Bottom-Up Tabulation

Every DP problem comes down to 3 questions:
1. **State**: Which variables uniquely describe a subproblem? For example, `dp[i]` = the minimum number of coins for amount `i`.
2. **Recurrence**: How do you get `dp[state]` from smaller states?
3. **Loop Direction**: In **0/1 Knapsack**, you can use each item at most once. So you loop over capacity **backwards** (`w = W..item`). In **Unbounded Knapsack** (*Coin Change*), you can reuse items. So you loop **forwards** (`w = item..W`).

```mermaid
flowchart LR
    Rec["1. Write Brute-Force Recursion"] --> Memo["2. Add Memo Cache (Top-Down)"]
    Memo --> Tab["3. Convert to Iterative Table (Bottom-Up)"]
    Tab --> Space["4. Compress 2D -> 1D Rolling Array"]
```

## Core DP Pattern Matrix

Most DP problems fit one of these patterns.

| Pattern | Typical State | Time / Space | Representative LeetCode |
| :--- | :--- | :--- | :--- |
| **1D Linear DP** | `dp[i]` | $O(n)$ / $O(1)$ after compression | *Climbing Stairs*, *House Robber*, *Decode Ways* |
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

- **Pitfall:** Don''t fill `dp` with `Integer.MAX_VALUE`. When you add `+ 1` to it, the value overflows and becomes `Integer.MIN_VALUE`. Use `amount + 1` as your "infinity" value instead.
- **LeetCode / NeetCode Classics to practice:** *House Robber*, *Coin Change*, *Partition Equal Subset Sum*, *Longest Common Subsequence*, *Edit Distance*, *Longest Increasing Subsequence*.

## Recommended Sources

- [GeeksforGeeks — Dynamic Programming Guide](https://www.geeksforgeeks.org/dynamic-programming/)
- [LeetCode — Dynamic Programming Study Plan](https://leetcode.com/studyplan/dynamic-programming/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('always-solvable-puzzle-levels-generate-the-solution-first', 'Always-solvable puzzle levels: generate the solution first', 'Random level generators have one classic failure: they produce a level that cannot be solved. For a...', 'algorithms', '["radar","gamedev","javascript","algorithms","showdev"]', NULL, 'published', '2026-12-04T08:37:57.093Z', '2026-12-04T08:37:57.093Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://dev.to/caelum_63008e24a76d670305/always-solvable-puzzle-levels-generate-the-solution-first-3cek', 'Dev.to · Algorithms & DS', 1, '> [!NOTE]
> **Source:** [Dev.to · Algorithms & DS](https://dev.to/caelum_63008e24a76d670305/always-solvable-puzzle-levels-generate-the-solution-first-3cek) · **Topic:** `Algorithms` · **Published:** Nov 28, 2026 · **Author:** Caelum

## Overview

Random level generators have one classic problem. Sometimes they make a level that nobody can solve. The fix in this post''s title is simple: generate the solution first, then build the level around it. (The source preview stops here, so read the full article for the details.)

## Key Metadata

- **Focus Area:** Algorithms
- **Detected Tags:** `gamedev`, `javascript`, `algorithms`, `showdev`
- **Origin Link:** [Read full article on Dev.to · Algorithms & DS](https://dev.to/caelum_63008e24a76d670305/always-solvable-puzzle-levels-generate-the-solution-first-3cek)

## Personal Study Notes

_Write down your key architecture lessons and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('application-communication-part-1-rest-grpc-sync-async', 'Application-to-Application Communication (Part 1): Sync vs Async, REST & gRPC for Java Engineers', 'A guide for Java backend engineers on how microservices talk: IPC vs inter-service calls, sync vs async trade-offs, Spring Boot REST clients, and gRPC with Protobuf.', 'backend', '["microservices","rest","grpc","spring-boot","java","distributed-systems"]', NULL, 'published', '2026-12-04T09:00:00.000Z', '2026-12-04T09:00:00.000Z', 15, '["Diagram","Math","Code"]', 1, 'Application-to-Application Communication', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **Series: Application-to-Application Communication in Distributed Systems**
> - **Part 1 (Current):** [Sync vs Async, REST APIs & gRPC](/posts/application-communication-part-1-rest-grpc-sync-async)
> - **Part 2:** [RabbitMQ, Apache Kafka & Alternative Channels](/posts/application-communication-part-2-rabbitmq-kafka-messaging)
> - **Part 3:** [Reliability, Idempotency, Outbox, Saga, CQRS & Event Sourcing](/posts/application-communication-part-3-reliability-outbox-saga-cqrs)
> - **Part 4:** [Real-World E-Commerce Architecture, Decision Matrix & 20 Senior Interview Q&As](/posts/application-communication-part-4-ecommerce-architecture-interviews)

**Suggested URL slug:** `/posts/application-communication-part-1-rest-grpc-sync-async`  
**Meta description:** Learn how applications talk to each other in Java microservices. Compare synchronous and asynchronous patterns, REST (RestTemplate, WebClient, `@HttpExchange`), and gRPC with Protocol Buffers.

---

When you split a monolith into services that you deploy on their own, something important changes. In-memory method calls disappear. Network boundaries take their place. Now every call between two applications can stall, time out, arrive out of order, or arrive twice. How you design these boundaries matters a lot. Good design gives you a resilient platform. Bad design gives you a distributed monolith that falls over whenever one dependency gets slow.

This 4-part series covers the full range of **application-to-application communication**. We look at it from the view of a Senior Java / Spring Boot engineer. In **Part 1**, we cover the basics of communication, synchronous vs asynchronous models, REST over HTTP, and gRPC over HTTP/2.

---

## Chapter 1: Introduction to Application-to-Application Communication

### What Is Application-to-Application Communication?

Application-to-application communication is how independent software processes share state, commands, or domain events. They do this across process or machine boundaries. In modern backend work, applications talk to each other for four main reasons:

1. **Read remote state** (for example, Order Service fetches the customer tier or pricing rules).
2. **Trigger remote actions** (for example, Order Service asks Payment Service to authorize a card).
3. **Broadcast domain facts** (for example, Payment Service announces `PAYMENT_CAPTURED`. Then Inventory, Accounting, and Notification can each react on their own).
4. **Integrate with other organizations** (for example, receiving Stripe webhooks or exchanging SFTP settlement files with a clearing bank).

### Monolithic vs Distributed Architecture & IPC vs Inter-Service Calls

In a **modular monolith**, all modules run inside the same JVM process. When you call `paymentService.charge(orderId)`, the JVM passes object references on the heap and stack. This takes nanoseconds. The call shares one ACID database transaction. And the compiler checks the Java interfaces for you.

In a **distributed microservices architecture**, things look different. Each service runs in its own OS process, usually in its own container or Kubernetes pod. Each one has its own memory space and its own database:

- **Inter-Process Communication (IPC)** usually means processes on the **same host** that talk to each other. They use Unix domain sockets, shared memory, pipes, or the localhost loopback.
- **Inter-Service Communication** goes between **separate hosts over a network**. This adds a lot of new costs: serialization overhead, DNS/service discovery, TLS handshakes, packet loss, partial failures, and services that deploy on different schedules.

### Taxonomy: Protocols, Styles, Frameworks & Brokers

Senior engineers keep these layers separate in their heads. They are not the same thing:

| Layer | Examples | Responsibility |
| :--- | :--- | :--- |
| **Transport / Network Protocol** | TCP, UDP, QUIC, HTTP/1.1, HTTP/2, AMQP 0-9-1 | Framing bytes, multiplexing, TLS, flow control |
| **Architectural Style** | REST, Event-Driven Architecture (EDA), CQRS | Rules for resources, how to decouple, how data flows |
| **RPC Framework** | gRPC, Apache Dubbo | Code generation, typed stubs, binary serialization |
| **Message Broker / Streaming** | RabbitMQ, Apache Kafka | Buffering, routing, durable logs, decoupling consumers |

### E-Commerce Running Example

In this whole series, we use one example: an e-commerce checkout platform. It has four core services:

- **Order Service**: Owns the order lifecycle (`PENDING`, `CONFIRMED`, `CANCELLED`).
- **Payment Service**: Authorizes and captures charges through external PSPs (payment service providers).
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

Look closely at the diagram. A real architecture almost never uses one mechanism everywhere. Edge clients speak HTTP/JSON to the gateway. Internal lookups that need low latency may use gRPC or REST. Side effects that cross domains (payments, notifications) flow asynchronously through a broker.

---

## Chapter 2: Synchronous vs Asynchronous Communication

### Synchronous Communication

In **synchronous communication**, the caller sends a request. Then it waits for a response before the current workflow can move on.

- **Request-Response Model**: The client sends `POST /payments/authorize`. Then it waits for `200 OK` or an error.
- **Blocking vs Non-Blocking I/O**:
  - **Blocking** (`RestTemplate`, the classic Servlet thread-per-request model): the OS/JVM thread sits idle on the socket until bytes come back. Java 21 **Virtual Threads** change this a bit. They unmount blocked virtual threads from the OS carrier threads, so blocking code becomes much cheaper (see [Java Virtual Threads Deep Dive](/posts/java-virtual-threads-deep-dive)).
  - **Non-Blocking** (`WebClient` on Netty Reactor): an event loop thread registers a callback or a reactive pipeline (`Mono`/`Flux`). While it waits, it handles other sockets.
  - Here''s the thing. Even with non-blocking I/O or Virtual Threads, **coupling in time still exists at the workflow level**. If the downstream service is down or slow, the caller''s request still stalls or fails.

#### Latency & Availability Coupling

Say Order Service calls Payment Service, Inventory Service, and Fraud Service one after another during checkout. All calls are synchronous. The total latency is now the sum of all their tail latencies. And the total availability is the product of every synchronous dependency:

$$
A_{\text{total}} = \prod_{i=1}^{n} A_i
$$

Let''s do the math. Say each of 4 services in a synchronous chain has $99.9\%$ uptime. Together, availability drops to $0.999^4 \approx 99.60\%$. That is more than **4× the monthly downtime budget** of a single service. It gets worse. Say Fraud Service pauses for 10 seconds because of GC pressure, and you have no tight timeouts. The upstream connection pools fill up. This causes a **cascading failure** across the whole platform.

### Asynchronous Communication

In **asynchronous communication**, the producer sends a command or event to a middle layer (a message queue or an event stream). It returns as soon as the broker confirms the message is stored safely. It does not wait for downstream consumers to finish their work.

- **Message-Driven (Command Queue)**: A point-to-point request sent to one specific worker queue (for example, `SendWelcomeEmail` through RabbitMQ).
- **Event-Driven Architecture (EDA)**: Producers broadcast immutable domain facts (`OrderCreated`). They don''t know which services subscribe.
- **Eventual Consistency**: Order Service commits `PENDING` locally and returns `202 Accepted` right away. Inventory and Payment update seconds (or milliseconds) later.
- **Decoupling & Fault Tolerance**: Say Notification Service crashes for 15 minutes. Orders keep flowing. The queued events get processed once Notification comes back.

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
> Asynchronous communication does **not** magically remove failures or guarantee delivery. Brokers can become unreachable. Messages can arrive twice. Consumer processing can fail halfway through. You still need idempotency, Outbox, and Dead-Letter Queues (we cover them in [Part 3](/posts/application-communication-part-3-reliability-outbox-saga-cqrs)).

---

## Chapter 3: REST API (HTTP)

### Architectural Style vs Protocol

A common mistake in interviews is to call REST a protocol. It is not. **HTTP** (`HTTP/1.1`, `HTTP/2`, `HTTP/3`) is the application protocol that carries the data. **REST (Representational State Transfer)** is an **architectural style**. Roy Fielding defined it. It is built around a few ideas: stateless communication, uniform resource identifiers (URIs), standard verbs, cacheability, and layered systems.

### HTTP Anatomy, Methods & Status Codes

A solid REST API uses HTTP meaning correctly. It does not push everything through `POST /doAction` and return `200 OK` for all of it:

| Method | Semantics | Safe? | Idempotent? | Typical Response Codes |
| :--- | :--- | :---: | :---: | :--- |
| `GET` | Read a resource representation | Yes | Yes | `200 OK`, `304 Not Modified`, `404 Not Found` |
| `POST` | Create a sub-resource or trigger an action | No | No | `201 Created` (`Location` header), `202 Accepted`, `409 Conflict` |
| `PUT` | Replace the whole resource at a known URI | No | Yes | `200 OK`, `204 No Content`, `404 Not Found` |
| `PATCH` | Update part of a resource | No | Conditional | `200 OK`, `422 Unprocessable Content` |
| `DELETE` | Remove a resource | No | Yes | `204 No Content`, `404 Not Found` |

The key status families:
- **`2xx`**: Success (`200`, `201`, `202` when an async job is accepted, `204`).
- **`4xx`**: The client made an error. **Do not retry** blindly (`400`, `401`, `403`, `404`, `409`, `422`, `429 Too Many Requests` with `Retry-After`).
- **`5xx`**: A server or temporary failure. These can get a limited number of retries with backoff (`502`, `503`, `504`).

### RESTful Design, Serialization & Security Essentials

1. **JSON Serialization**: In Spring Boot, Jackson turns Java `record` types and DTOs into JSON. Always register `JavaTimeModule` (Spring Boot sets it up for you). Write timestamps in ISO-8601 UTC (`Instant`). Never use server-local `LocalDateTime`.
2. **Error Contracts**: Use one standard error format, RFC 9457 (`ProblemDetail`, built into Spring Framework 6 / Spring Boot 3). Then consumers never have to parse random error shapes.
3. **Authentication & Authorization**:
   - External/edge calls: OAuth 2.0 / OIDC Bearer JWTs. The API Gateway or the Spring Security Resource Server (`JwtDecoder`) checks them.
   - Internal service-to-service: Mutual TLS (**mTLS** through a service mesh like Istio/Linkerd). Add scoped internal service tokens or pass along the user claims.
4. **Resilience**: Never trust the default HTTP client timeouts. They can be infinite. Set them yourself: connect timeout, read/response timeout, a limited number of retries (only on idempotent operations), and a Circuit Breaker (for example, Resilience4j).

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

Spring has put `RestTemplate` in maintenance mode. Still, you will see it in many older Spring Boot 2/3 codebases. If you use it, always add explicit timeouts through `ClientHttpRequestFactory`:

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

`WebClient` is built on Spring WebFlux and Reactor Netty. It is great when you need to combine several concurrent downstream calls without holding platform threads:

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

Spring Framework 6 / Spring Boot 3.2+ added declarative `@HttpExchange` interfaces. You pair them with the modern synchronous `RestClient`, which works well with Java 21 Virtual Threads. Together they feel like Feign, but you don''t need any external Netflix dependencies:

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
- You build public APIs, mobile/web BFFs, partner integrations, or CRUD resource APIs.
- You care most about human readability, debugging with `curl`/Postman, HTTP caching (`ETag`, `Cache-Control`), and tools that work everywhere.

**Limitations:**
- JSON is text. Parsing it and repeating field names in every payload costs more CPU and bandwidth. This hurts on internal hops with high fan-out.
- Over HTTP/1.1, head-of-line blocking and one-connection-per-request limits make multiplexing hard.
- Contracts are weak unless you add OpenAPI/JSON Schema discipline. For example, you may only find a breaking field rename late, at runtime.
- It is a poor fit for bidirectional streaming or for events that fan out to many services.

---

## Chapter 4: gRPC

### What Is gRPC & Why Google Built It

**gRPC** is an open-source, high-performance **Remote Procedure Call (RPC) framework**. Google created it, based on its internal Stubby system. The goal was to connect microservices written in many languages, both inside data centers and over edge/mobile links.

gRPC does not send untyped JSON over HTTP/1.1. Instead, it stands on two pillars:

1. **HTTP/2 Transport**: One long-lived TCP connection carries dozens of concurrent bidirectional streams. It also gives you binary framing, header compression (HPACK), and built-in flow control.
2. **Protocol Buffers (Protobuf)**: A language-neutral Interface Definition Language (IDL) and a compact binary wire format. On the wire, field names are replaced by small integer **field tags**.

### Strongly Typed `.proto` Contracts

With Protobuf, you define the service contract first. Field numbers (`= 1`, `= 2`) identify fields in the binary payload. This gives you safe backward and forward compatibility. There is one rule: never reuse a field tag you have retired.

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

HTTP/2 streams can carry any sequence of DATA frames in either direction. Because of this, gRPC supports four call shapes out of the box:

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

1. **Unary RPC**: The classic request-response (`CheckStock`). Great for fast service lookups.
2. **Server Streaming**: The client sends one subscription (`StreamStockUpdates`). The server then pushes live stock changes until the client cancels.
3. **Client Streaming**: The client uploads chunks or batches of telemetry. The server replies once, at the end (`UploadAuditLogs`).
4. **Bidirectional Streaming**: The client and server each send frames on their own, on the same stream (live chat, real-time pricing engines).

### Practical Java Spring Boot gRPC Example

We use the official Spring gRPC / `grpc-java` ecosystem (`io.grpc:grpc-stub`). The compiler generates `InventoryServiceGrpc.InventoryServiceImplBase` from the `.proto` file.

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

Always set a **gRPC deadline** (`withDeadlineAfter`) on your stubs. Then a slow server can never block your callers forever:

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
> Notice that gRPC uses **deadlines**, not simple per-hop timeouts. A deadline is an absolute timestamp, or a remaining budget, that travels across hops. Say Service A starts with a 2-second deadline. It spends 1.4 seconds before it calls Service B. Service B then gets only 600ms of budget left, automatically!

### REST vs gRPC Comparison

| Dimension | REST (HTTP + JSON) | gRPC (HTTP/2 + Protobuf) |
| :--- | :--- | :--- |
| **Underlying Mechanisms** | Usually HTTP/1.1 or HTTP/2; text JSON payloads | HTTP/2 multiplexed binary streams; compact binary Protobuf encoding |
| **Serialization** | Human-readable JSON / XML | Binary Protocol Buffers (needs a `.proto` schema) |
| **Payload Size** | Larger (repeated JSON keys, whitespace, numbers as strings) | Smaller (integer field tags + varint encoding) |
| **Streaming** | Limited (chunked HTTP, or add SSE/WebSocket) | Built-in streaming in 4 modes (Unary, Server, Client, Bi-di) |
| **Browser Compatibility** | Works in every browser (`fetch`, `curl`, proxies) | Needs a **gRPC-Web** proxy (Envoy), because browsers do not expose raw HTTP/2 trailers |
| **Development Complexity** | Easy setup; you can read payloads right in DevTools | Harder setup: `.proto` build plugins, schema versioning, binary debugging tools (`grpcurl`) |
| **Best Use Cases** | Public APIs, frontend BFFs, partner webhooks, simple CRUD | Internal microservice meshes, RPC across many languages, low-latency streaming, saving mobile bandwidth |

---

## Frequently Asked Questions (Part 1)

**Does switching from `RestTemplate` to `WebClient` remove synchronous coupling?**  
No. `WebClient` stops OS threads from blocking inside the caller JVM. But the HTTP call is still **coupled in time** at the business workflow level. If the payment service is down, checkout still fails.

**Can you use REST over HTTP/2?**  
Yes. HTTP/2 works with JSON REST APIs too. You get header compression and connection multiplexing. But REST still pays the cost of JSON serialization. It also lacks gRPC''s generated `.proto` contracts and built-in bidirectional RPC.

**Should every internal microservice switch from REST to gRPC?**  
Not always. Say all your internal services are Spring Boot apps with moderate traffic. Then REST with `@HttpExchange` + Virtual Threads is easier to debug and maintain. Bring in gRPC where you really need strict cross-language contracts, streaming, or efficient serialization. Those benefits must be worth the work of managing `.proto` files over time.

---

## Part 1 Key Decisions & Next Step

- Use **synchronous calls (REST or gRPC)** only when the caller really needs an answer right away to continue (for example, checking the current catalog price or validating auth).
- Choose **REST** for public, partner, and browser-facing APIs and standard CRUD. Choose **gRPC** for internal RPC with high fan-out, streaming, and contracts between services in different languages.
- **Next in Part 2:** What about workflows that should **not** wait for downstream services? We take a deep look at **RabbitMQ**, **Apache Kafka**, **WebSockets**, **SSE**, **Webhooks**, and **SFTP** in [Application-to-Application Communication (Part 2): RabbitMQ, Kafka & Messaging Channels](/posts/application-communication-part-2-rabbitmq-kafka-messaging).
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('application-communication-part-2-rabbitmq-kafka-messaging', 'Application-to-Application Communication (Part 2): RabbitMQ, Kafka & Messaging Channels', 'A deep look at RabbitMQ message queues and Apache Kafka event streaming, a fair 10-point comparison, plus WebSockets, SSE, Webhooks, SFTP, and shared database pitfalls.', 'backend', '["rabbitmq","kafka","messaging","event-driven","spring-boot","websockets","webhooks"]', NULL, 'published', '2026-12-04T10:00:00.000Z', '2026-12-04T10:00:00.000Z', 13, '["Diagram","Code"]', 1, 'Application-to-Application Communication', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **Series: Application-to-Application Communication in Distributed Systems**
> - **Part 1:** [Sync vs Async, REST APIs & gRPC](/posts/application-communication-part-1-rest-grpc-sync-async)
> - **Part 2 (Current):** [RabbitMQ, Apache Kafka & Alternative Channels](/posts/application-communication-part-2-rabbitmq-kafka-messaging)
> - **Part 3:** [Reliability, Idempotency, Outbox, Saga, CQRS & Event Sourcing](/posts/application-communication-part-3-reliability-outbox-saga-cqrs)
> - **Part 4:** [Real-World E-Commerce Architecture, Decision Matrix & 20 Senior Interview Q&As](/posts/application-communication-part-4-ecommerce-architecture-interviews)

**Suggested URL slug:** `/posts/application-communication-part-2-rabbitmq-kafka-messaging`  
**Meta description:** Learn asynchronous messaging in Java Spring Boot. Understand RabbitMQ exchanges and DLQs, Apache Kafka partitions and consumer groups, RabbitMQ vs Kafka trade-offs, WebSockets, SSE, Webhooks, and SFTP.

---

In [Part 1](/posts/application-communication-part-1-rest-grpc-sync-async), we saw how synchronous REST and gRPC calls tie services together. One service''s availability and tail latency affect the other. Now think about an e-commerce checkout. Sometimes it does not need the downstream work to finish right away. Sometimes many domains must react to the same business event, each on their own. In these cases, asynchronous messaging becomes essential.

But "use a message queue" is not one single choice. **RabbitMQ** is a smart broker, or message queue. **Apache Kafka** is a distributed, append-only event streaming log. They store and deliver messages in very different ways. In **Part 2**, we take both systems apart. We also look at WebSockets, SSE, Webhooks, SFTP, and the Shared Database anti-pattern.

---

## Chapter 5: Message Queue: RabbitMQ

### How a Message Broker Works

A **message broker** sits between producers and consumers, so they don''t depend on each other directly. It accepts messages and routes them into durable buffers. Then it delivers them to workers at a pace they can handle.

In **RabbitMQ** (which usually speaks **AMQP 0-9-1**), producers **never publish directly to a queue**. Instead, they publish to an **Exchange**. The exchange checks its bindings and routing rules. Then it puts copies of the message into one or more **Queues**.

### The 4 RabbitMQ Exchange Types

1. **Direct Exchange**: Routes a message when its `routingKey` matches the binding key **exactly** (for example, `payment.process`). This is ideal for targeted worker queues.
2. **Topic Exchange**: Matches routing keys made of dot-separated words, with wildcards. `*` matches one word. `#` matches zero or more words. Example: `order.#` sends `order.created` and `order.cancelled.eu` to audit queues, while `order.created` also goes to billing.
3. **Fanout Exchange**: Sends every incoming message to **all** bound queues. It ignores the routing key. You can use it to clear local caches across pods or to fan out notifications.
4. **Headers Exchange**: Routes based on AMQP message header attributes (`x-match: all` or `any`), not routing keys. This is useful when you route on several metadata attributes at once.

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

- **Durable Queues & Persistent Messages**: If you declare a queue with `durable = true`, its metadata survives broker restarts. If you set the message delivery mode to `PERSISTENT`, the payload is written to disk. In clustered RabbitMQ, pair this with quorum queues. They replicate data with Raft for durability.
- **Manual Acknowledgment (`AckMode.MANUAL`)**: Never use auto-ack for important business work. With manual ack, say a consumer crashes in the middle of processing. RabbitMQ sees the closed channel. It then sends the unacknowledged message to another worker right away.
- **Prefetch (`basicQos`) & Concurrency**: With `prefetch = 10`, RabbitMQ pushes at most 10 unacknowledged messages to one consumer at a time. Without this limit, one fast pod could grab thousands of jobs into RAM while the other pods sit idle.
- **Retry Queues & Dead-Letter Queues (DLQ)**: Sometimes a message fails because of a temporary problem. You can route it through a Dead-Letter Exchange (`x-dead-letter-exchange`) into a TTL wait queue. After a delay (`5s`, `30s`), it goes back for another try. Messages that will never succeed ("poison pills") go to a **DLQ**, where an operator can inspect them.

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

- **Transactional Emails & PDF Invoices**: Traffic spikes get spread out across background worker pools. Your HTTP APIs don''t slow down.
- **Background Jobs & Web Scraping**: Fair dispatch (`prefetch=1`) spreads long-running jobs evenly across workers of different sizes.
- **Command-Style Payment & Fulfillment Tasks**: Complex routing by region, priority queue, or customer tier (`orders.vip.eu`).

---

## Chapter 6: Event Streaming: Apache Kafka

### What Apache Kafka Is

**Apache Kafka** is not a classic queue. A classic queue deletes a message once a consumer acknowledges it. Kafka does not. Kafka is a **distributed, partitioned, append-only commit log**. It is built for durable event streaming at high throughput.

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

Here are the key building blocks:

- **Brokers & Cluster**: Kafka runs as a cluster of brokers. **KRaft** (Kafka Raft metadata mode) coordinates them. KRaft replaces the old ZooKeeper setup.
- **Topic & Partitions**: A Topic (`orders.events`) is split into $N$ ordered, immutable **Partitions**. Each record gets an **Offset** (`0, 1, 2, ...`) inside its partition. The offset only ever goes up.
- **Partitioning & Message Ordering**: Kafka guarantees **strict FIFO ordering only inside a single partition**. It does not guarantee order across a whole topic. So you pass `orderId` or `customerId` as the record **key**. Kafka hashes the key, so all events for that entity go to the same partition.
- **Consumer Groups**: A consumer group lets many instances read in parallel. The rule is simple: **inside one group, each partition goes to at most one consumer instance**. If you add more consumer instances than partitions, the extra ones sit idle. On the other hand, **different consumer groups** (`payment-service`, `analytics-pipeline`, `audit-log`) each read the exact same stream on their own. They move at their own pace and don''t compete.
- **Offsets & Event Replay**: Kafka keeps events on disk based on **retention policies**. For example: 7 days, size limits, or **log compaction**, which keeps the latest state for each key. So after a bug fix, or when you add a new microservice, you can reset offsets. Then you **replay historical events** cleanly.
- **Replication & Durability**: Each partition has one **Leader** and $R-1$ **Followers**. Set `acks=all`, `enable.idempotence=true`, and broker/topic `min.insync.replicas=2` (with replication factor 3). With this setup, committed events survive the crash of a single broker. You lose no data.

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

Here are the recommended Spring Boot `application.yml` reliability settings for the producer and consumer:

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

- **High-Throughput Event Streams**: Kafka uses sequential disk I/O, OS page-cache zero-copy (`sendfile`), and producer batching/compression. This lets it scale smoothly to millions of events per second.
- **Multiple Independent Consumers**: You publish `ORDER_CREATED` once. Billing, Inventory, Fraud ML, Search Indexing, and Data Warehouse each read it at their own speed.
- **Real-Time Analytics & Data Pipelines (CDC / Debezium)**: You stream database changelogs into Kafka Streams, Flink, or ClickHouse.
- **Auditability & Replay**: You can rebuild broken read projections. You can also start brand-new services from the stored event history.

---

## Chapter 7: RabbitMQ vs Apache Kafka

Neither RabbitMQ nor Kafka is better in every case. If you treat them as the same, you get fragile systems. For example, you might force Kafka to act like a priority job queue for each message. Or you might force RabbitMQ to store 30 days of analytics logs for replay.

| Dimension | RabbitMQ | Apache Kafka |
| :--- | :--- | :--- |
| **Messaging Model** | Smart broker pushes messages to competing workers | Dumb broker / smart consumer that pulls from an append-only log |
| **Message Storage** | In-memory queues with disk persistence/paging; **deleted on ACK** | Sequential immutable log segments on disk, kept whether read or not |
| **Retention** | Short-lived (until ACKed, TTL expires, or the queue overflows) | Time-based (`7d`), size-based, or key-compacted retention |
| **Consumer Behavior** | Competing consumers share one queue; delivery is tracked per message | Consumer groups own partitions; each group tracks its own offsets |
| **Ordering** | FIFO per queue (breaks when there are many competing consumers or requeues) | Strict FIFO per **partition** (kept across retries if the consumer pauses or routes to a retry topic) |
| **Throughput** | Built for low-latency routing and moderate-to-high task queues | Built for huge sequential throughput with batching & zero-copy |
| **Routing Capabilities** | Rich built-in routing (Direct, Topic wildcards, Fanout, Headers) | Simple topic + partition key routing (filtering happens in consumers/streams) |
| **Retry & Failure Handling** | Built-in NACK/requeue, TTL queues, and DLX/DLQ per message | The consumer must handle retries (local backoff, non-blocking retry topics, DLT) |
| **Event Replay** | Not possible once a message is consumed and ACKed | Built in: reset the consumer group offset to a timestamp or to offset `0` |
| **Operational Complexity** | Easier to run for small-to-medium setups; quorum queues for HA | More ops work from day one: partition planning, rebalance tuning, consumer lag monitoring |

### Practical Recommendations

- **Choose RabbitMQ when** you need any of these: spreading tasks across worker pools, complex routing rules, priority queues, per-message TTL/delays, or request-reply job flows where you can throw messages away once done.
- **Choose Apache Kafka when** you need any of these: sending high volumes of events to many independent services, strict ordering per entity, event replay, stream processing, or CDC data pipelines.
- **Hybrid Pattern**: Many mature Java platforms use both. **Kafka** is the central event backbone (`orders.events`, `payments.events`). **RabbitMQ** runs inside the Notification domain. There it handles fine-grained email/SMS retry backoff and priority queues.

---

## Chapter 8: Other Communication Methods

REST, gRPC, RabbitMQ, and Kafka are not the whole story. Senior backend engineers often work with four more mechanisms. Each one has clear strengths and real pitfalls.

### 1. WebSocket

- **How it works**: It starts as an HTTP `Upgrade: websocket` handshake. Then it turns into a long-lived, full-duplex TCP connection. Both client and server can push frames at any time.
- **Use cases**: Live chat, shared whiteboards, multiplayer game state, two-way trading terminals.
- **Limitations**: The connections hold state, so horizontal scaling gets harder. You need sticky sessions or a Redis/RabbitMQ STOMP pub-sub backplane across pods. It is also harder to cache or load balance behind standard L7 REST proxies.

### 2. Server-Sent Events (SSE)

- **How it works**: It is a normal HTTP response (`Content-Type: text/event-stream`) that stays open. The server pushes UTF-8 text events to the client, in one direction. The browser''s `EventSource` reconnects automatically and can resume with `Last-Event-ID`.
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

- **Use cases**: Order tracking timelines, LLM token streaming, live operations dashboards.
- **Limitations**: One direction only (server to client). HTTP/1.1 limits how many connections a browser opens per origin (6 tabs). HTTP/2 makes this much less of a problem.

### 3. Webhooks (HTTP Callbacks)

- **How it works**: You don''t poll Stripe or GitHub. Instead, you register an HTTPS callback URL. When an event happens, the third party sends a `POST` request to your endpoint.
- **Production requirements**:
  - Check the cryptographic **HMAC-SHA256 signature** (`Stripe-Signature`) before you trust the payload. Use a constant-time comparison.
  - Check that the timestamp is within the allowed window. This blocks replay attacks.
  - Put the raw, verified payload into RabbitMQ/Kafka and return `200 OK` fast. Slow webhook handlers make the sender retry, and you get duplicate deliveries.

### 4. SFTP / Batch File Transfer

- **How it works**: Systems exchange CSV, XML (ISO 20022), or JSON batch files on a schedule. They use the SSH File Transfer Protocol.
- **Use cases**: End-of-day bank settlements, clearinghouse reconciliation, ERP/legacy partner feeds.
- **Limitations**: High latency (minutes to 24 hours). Schema parsing breaks easily. You might read a file that is only half written (so write to `.tmp`, then do an atomic `rename`). And without file checksum tracking, you risk loading the same batch twice.

### 5. Shared Database (The Distributed Monolith Trap)

- **What it is**: Two or more services read and write directly to the same SQL tables.
- **Why it is an anti-pattern**:
  - **Schema coupling**: You change one column in `orders`, and Deployment B suddenly breaks.
  - **Hidden invariant leaks**: Another app skips the Order Service APIs and changes the status directly. No domain validation runs, and no domain events go out.
  - **Lock & pool contention**: Heavy analytics queries from Service B use up connection pools and take row locks. This hurts Service A''s checkout SLA.
- **Exception**: It is only OK for a short time, as a migration seam (Strangler Fig). Even then, use strict read-only database views and have a clear plan to remove it.

---

## Frequently Asked Questions (Part 2)

**Why does RabbitMQ use Exchanges instead of publishing directly to Queues?**  
The extra layer protects producers from topology changes. Order Service only knows about `orders.topic.exchange`. Later, you can bind a Fraud queue or an Audit queue to that exchange. You don''t change a single line of Order Service code.

**If I need strict ordering across 10,000 orders/sec in Kafka, how many partitions should I create?**  
Kafka keeps strict order *per partition*, not across all partitions. If you partition by `orderId` or `customerId`, all events for the same order arrive in order. At the same time, dozens of partitions can scale out across consumer instances.

**When is SSE better than WebSocket?**  
When updates only flow from server to client (live dashboards, AI response streaming, order status updates). SSE runs over plain HTTP. It works well through corporate proxies and CDNs. And it reconnects automatically.

---

## Part 2 Key Decisions & Next Step

- Use **RabbitMQ** for routed task queues, balancing load across workers, delays, and jobs you can throw away when done. Use **Apache Kafka** for durable event streams that many consumers read and can replay, and for high-throughput pipelines.
- Use **SSE** for server-push feeds and **WebSockets** for two-way real-time interaction. Use **Webhooks** for callbacks from external partners and **SFTP** for legacy financial batches. Avoid **Shared Databases** across service boundaries.
- **Next in Part 3:** How do you make communication truly reliable when you face crashes, duplicates, and network partitions? Read [Reliability, Idempotency, Outbox, Saga, CQRS & Event Sourcing](/posts/application-communication-part-3-reliability-outbox-saga-cqrs).
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('application-communication-part-3-reliability-outbox-saga-cqrs', 'Application-to-Application Communication (Part 3): Reliability, Outbox, Saga & CQRS', 'How to build reliable distributed communication in Java: delivery guarantees vs idempotent processing, retries with jitter, circuit breakers, Transactional Outbox, Saga orchestration, CQRS, and Event Sourcing.', 'system-design', '["distributed-systems","idempotency","outbox-pattern","saga-pattern","cqrs","event-sourcing","resilience4j","java"]', NULL, 'published', '2026-12-04T11:00:00.000Z', '2026-12-04T11:00:00.000Z', 11, '["Diagram","Math","Code"]', 1, 'Application-to-Application Communication', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **Series: Application-to-Application Communication in Distributed Systems**
> - **Part 1:** [Sync vs Async, REST APIs & gRPC](/posts/application-communication-part-1-rest-grpc-sync-async)
> - **Part 2:** [RabbitMQ, Apache Kafka & Alternative Channels](/posts/application-communication-part-2-rabbitmq-kafka-messaging)
> - **Part 3 (Current):** [Reliability, Idempotency, Outbox, Saga, CQRS & Event Sourcing](/posts/application-communication-part-3-reliability-outbox-saga-cqrs)
> - **Part 4:** [Real-World E-Commerce Architecture, Decision Matrix & 20 Senior Interview Q&As](/posts/application-communication-part-4-ecommerce-architecture-interviews)

**Suggested URL slug:** `/posts/application-communication-part-3-reliability-outbox-saga-cqrs`  
**Meta description:** Learn how to prevent lost events, duplicate charges, and cascading failures in Java microservices. We use idempotency, Resilience4j circuit breakers, the Transactional Outbox pattern, Saga, CQRS, and Event Sourcing.

---

Adding Kafka or RabbitMQ to a microservice architecture does not make it reliable by itself. Networks drop packets right after a database commit. Consumers crash after charging a credit card but before acknowledging the offset. Downstream payment gateways stall under load.

In **Part 3**, we look at the reliability building blocks and architectural patterns that every Senior Java Backend Engineer uses. With them, you can build distributed workflows that are safe.

---

## Chapter 9: Communication Reliability in Distributed Systems

### Delivery Semantics vs Business-Level Processing Guarantees

Distributed messaging systems offer three delivery models. Be careful here. If you mix up **broker delivery** with **business-level execution**, you get subtle money bugs:

1. **At-Most-Once Delivery**: Fire-and-forget (`acks=0`, or auto-ack before processing). If a packet drops or a pod restarts in the middle of the handler, the event is lost forever. This is fine for non-critical clickstream metrics. It is **never** fine for payments or orders.
2. **At-Least-Once Delivery**: This is the standard baseline (`acks=all`, with manual ACK/offset commit *after* processing). Now picture this. A consumer processes an order and updates its database. Then it crashes **10 milliseconds before it sends the ACK**. The broker sends the same message again to another instance. You now have a **duplicate delivery**.
3. **Exactly-Once Delivery vs Effectively-Once Processing**:
   - **Broker-level Exactly-Once Semantics (EOS)** only covers writes inside Kafka itself. An example is Kafka''s idempotent producer plus transactional read-process-write `KafkaStreams`. It **cannot** cover an external PostgreSQL write and an HTTP call to Stripe.
   - So in microservices, real end-to-end safety comes from **At-Least-Once Delivery + Idempotent Consumers**. Together they give you **effectively-once business processing**.

### Idempotency & Duplicate Message Handling

An operation is **idempotent** if running it $N$ times gives the exact same business state as running it once ($f(f(x)) = f(x)$).

#### Protecting Synchronous REST APIs (`Idempotency-Key`)

For `POST /api/v1/payments/charge`, the client sends a UUID in an `Idempotency-Key` header. You store `(idempotency_key, request_hash, response_status, response_body)` in PostgreSQL or Redis. Say the client gets a 504 gateway timeout and retries. Your API returns the original result. It does not charge the card a second time.

#### Protecting Asynchronous Consumers (`processed_events` Table)

How do you make a Spring Boot Kafka/RabbitMQ consumer idempotent? The cleanest way is to record the `event_id` in a `processed_events` table. You do this **inside the exact same local ACID database transaction** as the domain change:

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

What if two duplicate events race at the same time? PostgreSQL''s primary key lock blocks the second transaction until the first one finishes. If the first commits, the second gets `inserted == 0` and skips. If the first rolls back, the second can retry safely.

### Retry Strategies, Exponential Backoff & Jitter

You should not retry every failure:
- **Do NOT retry** `400 Bad Request`, JSON deserialization bugs, or `InsufficientFundsException`. Send these straight to a **Dead-Letter Queue (DLQ)**. This stops endless poison-pill loops.
- **DO retry** temporary socket timeouts, `503 Service Unavailable`, or PostgreSQL deadlock/serialization errors. Use **exponential backoff with random jitter**. Otherwise, thousands of retrying pods line up in sync and create a thundering herd:

$$
\text{delay} = \text{Uniform}\!\left(0,\ \min\left(\text{cap},\ \text{base} \cdot 2^{\text{attempt}}\right)\right)
$$

### Timeouts, Circuit Breaker & Bulkhead Patterns

Without strict failure boundaries, one slow dependency can take down your whole fleet:

```mermaid
stateDiagram-v2
    [*] --> Closed
    Closed --> Open : "Failure rate > 50% (sliding window)"
    Open --> HalfOpen : "Wait duration elapsed (e.g. 30s)"
    HalfOpen --> Closed : "Permitted test calls succeed"
    HalfOpen --> Open : "Test calls still failing"
```

1. **Timeout Management**: Every network client must set a connect timeout, a socket read timeout, and pass along request deadlines (we covered this in [Part 1](/posts/application-communication-part-1-rest-grpc-sync-async)).
2. **Circuit Breaker**: Once downstream errors cross a threshold, it fails fast (`CallNotPermittedException`). This protects the struggling service. It also frees caller threads right away.
3. **Bulkhead Pattern**: It gives each dependency its own thread pool or semaphore permits. So slow calls to Fraud Service cannot starve checkout traffic to Inventory Service (see [Chapter 3 of Java Backend Handbook](/books/java-backend-handbook/03-concurrency-and-virtual-threads)).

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

Here is a tricky case with Kafka retry topics (`orders.events` -> `orders.events.retry-5s`). Say a failed `ORDER_UPDATED` event goes to the retry topic. Meanwhile, a later `ORDER_CANCELLED` event keeps moving on the main partition. The retry then lands last and can **invert the state**. To protect against old, out-of-order events, add a `version` / `sequenceNumber` that only goes up to each entity event. Then reject any update where `incoming.version <= current.version`.

---

## Chapter 10: Important Distributed Systems Patterns

### 1. The Transactional Outbox Pattern (Solving Dual-Write)

Look at the classic **dual-write bug**:

```java
orderRepository.save(order);          // 1. PostgreSQL COMMIT succeeds
kafkaTemplate.send("orders", event);  // 2. Pod OOMs or Kafka times out -> LOST EVENT!
```

What if you publish *inside* `@Transactional`, before the DB commit? It still breaks. Kafka might succeed while PostgreSQL rolls back on a constraint violation. Now you have **phantom events** for orders that do not exist! You cannot put PostgreSQL and Kafka inside one fast ACID transaction. The only way is slow 2PC/XA locking.

The **Transactional Outbox Pattern** solves this cleanly. You save the business entity and an `outbox_events` row **in the exact same local PostgreSQL transaction**. Then, separately and asynchronously, you stream the outbox row to Kafka/RabbitMQ.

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

- **Polling Publisher**: A scheduled worker runs `SELECT * FROM outbox_events WHERE published_at IS NULL ORDER BY created_at LIMIT 100 FOR UPDATE SKIP LOCKED`. It publishes to Kafka and sets `published_at`. It is simple to deploy and needs no extra infra. The cost is a bit more DB polling load and latency (~100–500ms).
- **CDC (Debezium)**: It reads PostgreSQL''s Write-Ahead Log (WAL) directly. It streams new `outbox_events` inserts to Kafka in under a second, with zero polling queries on the DB. The cost is that you must run Kafka Connect + Debezium.
- Both methods guarantee **at-least-once** sending. So downstream consumers **still need idempotency**.

### 2. The Saga Pattern (Distributed Transactions)

In microservices, each service owns its own database. Classic Two-Phase Commit (`2PC` / XA) holds locks across remote services. It kills throughput. And it blocks when a coordinator fails.

A **Saga** models a business process across many services as a series of local ACID transactions. If step $k$ fails, the Saga runs **compensating transactions** ($C_{k-1}, \dots, C_1$). These undo the earlier committed steps in a business sense.

#### Choreography vs Orchestration

- **Choreography**: Services react to domain events directly (`ORDER_CREATED` -> Payment -> `PAYMENT_FAILED` -> Inventory releases -> Order cancels). There is almost no central coordinator. This works great for 2–4 steps. But when 8+ services react to each other, the flow gets hard to trace.
- **Orchestration**: A dedicated coordinator gives each step an explicit command (`ReserveInventory` -> `AuthorizePayment`). This could be an `OrderSagaOrchestrator` state machine, or Temporal/Camunda. On failure, it calls the compensations (`ReleaseInventory`, `CancelOrder`). You get clear visibility and easy timeout handling. The cost is that you must maintain the orchestrator service.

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
> Compensating actions must also be **idempotent and retryable**. They are a "semantic undo", like `RefundPayment` or `ReleaseReservation`. You cannot really rewind time after you send an email or call an external PSP.

### 3. CQRS (Command Query Responsibility Segregation)

**CQRS** splits your data into two models. The **Write (Command) Model** uses normalized tables that enforce strict rules (invariants). The **Read (Query) Model** uses denormalized projections built for fast UI queries (Elasticsearch, Redis, or read-optimized Postgres views).

- **When it helps**: Order Service stores normalized orders + line items in PostgreSQL. It publishes `ORDER_CREATED` / `PAYMENT_CAPTURED` / `SHIPMENT_DISPATCHED` events to Kafka. A separate Search/Dashboard projection then writes one flat JSON document per order. Customer support can filter orders instantly.
- **Trade-off**: Read models are **eventually consistent**. Don''t use CQRS everywhere. For simple CRUD services, a standard SQL read replica is enough.

### 4. Event Sourcing

Normally, you overwrite a row''s current state (`UPDATE orders SET status = ''SHIPPED''`). **Event Sourcing** works differently. It saves every state change as an immutable sequence of domain events in an **Event Store** (`OrderPlaced`, `PaymentCaptured`, `OrderShipped`). To get the current state of an entity, you replay (fold) its event stream. You can speed this up with periodic **snapshots**.

- **Advantages**: Full audit history, time-travel debugging, and the ability to build new projections from day one, after the fact.
- **Trade-offs**: It is hard to learn. Schema upcasting gets complex when old events change over the years. Querying is awkward unless you pair it with CQRS read projections. For most enterprise Java microservices, **relational state + Transactional Outbox** gives you 90% of the event-driven benefits with much less complexity.

---

## Frequently Asked Questions (Part 3)

**Why can''t we just wrap a Kafka `send()` inside Spring `@Transactional` and skip the Outbox table?**  
Because `KafkaTransactionManager` only rolls back Kafka''s internal transaction coordinator. It is **not** a distributed 2PC coordinator across PostgreSQL and Kafka. Say the JVM crashes right after PostgreSQL commits but before `KafkaTransactionManager` commits (or the other way around). The two states drift apart, and nobody notices.

**What is the difference between a retry and a Circuit Breaker?**  
A **retry** tries to get past a short glitch on a single request. A **Circuit Breaker** stops calling a downstream service that is already broken. It does this for *all* incoming requests, for a cooldown window, so latency doesn''t pile up.

**Does Event Sourcing require Kafka?**  
No. Kafka is often used for *event streaming between services*. An Event Store handles optimistic locking for each aggregate cleanly. It could be EventStoreDB, Marten, or an indexed `domain_events` table in PostgreSQL with optimistic concurrency `UNIQUE(aggregate_id, version)`.

---

## Part 3 Key Decisions & Next Step

- Keep business processing safe with **At-Least-Once Delivery + Idempotent Consumers** (a `processed_events` table inside the local DB transaction).
- Never dual-write to a database and a message broker. Use the **Transactional Outbox Pattern** instead.
- Coordinate workflows across services with **Sagas + Compensating Transactions**. Protect synchronous boundaries with **Timeouts, Bulkheads, and Circuit Breakers**.
- **Next in Part 4:** We put everything together. You get a complete **Spring Boot E-Commerce Reference Architecture**, a full **Technology Decision Matrix**, and **20 Senior Backend Interview Questions & Answers** in [Part 4](/posts/application-communication-part-4-ecommerce-architecture-interviews).
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('application-communication-part-4-ecommerce-architecture-interviews', 'Application-to-Application Communication (Part 4): E-Commerce Architecture & 20 Interview Q&As', 'A full Spring Boot e-commerce communication blueprint (API Gateway, Kafka, Redis, Postgres Outbox), failure playbooks, a technology decision matrix, and 20 Senior Java interview Q&As.', 'system-design', '["system-design","ecommerce-architecture","spring-boot","kafka","microservices","interview-questions","java"]', NULL, 'published', '2026-12-04T12:00:00.000Z', '2026-12-04T12:00:00.000Z', 13, '["Diagram","Code"]', 1, 'Application-to-Application Communication', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **Series: Application-to-Application Communication in Distributed Systems**
> - **Part 1:** [Sync vs Async, REST APIs & gRPC](/posts/application-communication-part-1-rest-grpc-sync-async)
> - **Part 2:** [RabbitMQ, Apache Kafka & Alternative Channels](/posts/application-communication-part-2-rabbitmq-kafka-messaging)
> - **Part 3:** [Reliability, Idempotency, Outbox, Saga, CQRS & Event Sourcing](/posts/application-communication-part-3-reliability-outbox-saga-cqrs)
> - **Part 4 (Current):** [Real-World E-Commerce Architecture, Decision Matrix & 20 Senior Interview Q&As](/posts/application-communication-part-4-ecommerce-architecture-interviews)

**Suggested URL slug:** `/posts/application-communication-part-4-ecommerce-architecture-interviews`  
**Meta description:** A complete Java Spring Boot microservices architecture example that combines REST, Kafka, PostgreSQL Outbox, and Redis. It includes failure-handling playbooks, a protocol selection matrix, and 20 Senior Backend interview questions.

---

In Parts 1–3, we covered a lot. We looked at synchronous protocols ([REST & gRPC](/posts/application-communication-part-1-rest-grpc-sync-async)), asynchronous brokers ([RabbitMQ & Kafka](/posts/application-communication-part-2-rabbitmq-kafka-messaging)), and the basics of reliability ([Idempotency, Outbox & Saga](/posts/application-communication-part-3-reliability-outbox-saga-cqrs)).

In **Part 4**, we bring all of those choices together into one concrete **Spring Boot E-Commerce Architecture**. We walk through 6 real production failure scenarios. Then we share a practical **Decision-Making Matrix**. We finish with **20 Senior Backend Developer Interview Questions & Answers**.

---

## Chapter 11: Real-World E-Commerce Architecture in Java Spring Boot

### System Topology

Each business service owns its own PostgreSQL schema. Each one uses Redis for fast idempotency/status caching and for rate limiting (see [Designing a Distributed Rate Limiter](/posts/designing-distributed-rate-limiter)). The services talk to each other asynchronously over **Apache Kafka**, using the Transactional Outbox pattern.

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

1. **The client submits checkout** (`POST /api/v1/orders`) with an `Idempotency-Key`.
2. **Order Service** checks Redis/DB for the idempotency key. It saves `Order(status=PENDING)` + `outbox_events(ORDER_CREATED)` in **one PostgreSQL transaction**. Then it returns `202 Accepted` right away (`{ orderId, status: "PENDING" }`).
3. **Outbox Relay / Debezium** publishes `ORDER_CREATED` to the Kafka topic `orders.events`, keyed by `orderId`.
4. **Payment Service** consumes `ORDER_CREATED` and checks `processed_events`. It authorizes the charge with the external PSP. Resilience4j timeout, retry, and circuit breaker protect this call. Then it saves `Payment` + `outbox_events(PAYMENT_SUCCESS | PAYMENT_FAILED)`.
5. **Inventory Service** consumes `PAYMENT_SUCCESS` and reserves stock (`UPDATE inventory SET available = available - qty WHERE sku = ? AND available >= qty`). It emits `INVENTORY_RESERVED`. If stock runs out, it emits `INVENTORY_DEPLETED` instead, which triggers a Saga refund.
6. **Order Service** consumes `INVENTORY_RESERVED` or `PAYMENT_FAILED`. It sets the final order state (`CONFIRMED` or `CANCELLED`). It also pushes live status updates to the client over **SSE** (`/api/v1/orders/{id}/stream`).
7. **Notification Service** consumes the final events (`CONFIRMED`, `CANCELLED`) on its own. It sends confirmation emails or failure alerts.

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

Every Kafka event carries envelope metadata (`eventId`, `correlationId`, `causationId`, `schemaVersion`, `occurredAt`). This metadata is used for distributed tracing and idempotency:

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

1. **Payment Timeout**: Payment Service sets a strict 3-second HTTP timeout on calls to the external PSP. It also sends `orderId` as the PSP idempotency key. On timeout, it has two options. It can retry once with backoff. Or it can ask the PSP for the status (`GET /charges?idempotency_key=...`) before it decides the payment failed. Either way, it avoids blind double-charges.
2. **Duplicate Events**: Every Kafka consumer runs an atomic `INSERT INTO processed_events ... ON CONFLICT DO NOTHING` inside its `@Transactional` business block. Duplicate deliveries get acknowledged and safely thrown away.
3. **Consumer Failure (Pod Crash Mid-Processing)**: We use `enable-auto-commit: false`, and manual acknowledgment runs *after* the database commit. So a crashing pod never moves the consumer group offset forward. Kafka rebalances that partition to a healthy pod. That pod processes the message again cleanly, thanks to idempotency.
4. **Broker Unavailable**: Order Service still commits customer orders + `outbox_events` rows into PostgreSQL. Checkout stays available. When Kafka comes back, the Outbox Relay/Debezium catches up on its own and drains the backlog.
5. **Database Transaction Failure**: Say `OrderRepository.save()` or `OutboxRepository.save()` fails. The whole `@Transactional` block rolls back. No partial order is stored, and no phantom `ORDER_CREATED` event goes out. The client gets a `5xx` and can safely retry with the same `Idempotency-Key`.
6. **Service Unavailable (e.g., Inventory or Notification Down)**: Kafka keeps events on disk for the retention window (for example, 7 days). Order checkout is not affected (`202 Accepted`). When the down services restart, they catch up on their own from their last committed offset.

---

## Chapter 12: Decision-Making Guide

No single protocol fits every workload. Choose based on these factors: **latency budget**, **coupling tolerance**, **throughput**, **consistency requirements**, **payload contracts**, and how mature your team is at operations (**team operational maturity**).

### Communication Technology Selection Matrix

| Requirement | Recommended Technology | Why It Fits |
| :--- | :--- | :--- |
| Get a customer profile or catalog page | **REST (HTTP + JSON)** | Cacheable (`ETag` / CDN), works natively in browsers, easy to debug |
| Internal microservice RPC with high fan-out and low latency | **gRPC (HTTP/2 + Protobuf)** | Multiplexed binary framing, small payloads, strict `.proto` contracts, deadlines |
| Background email, invoice PDF, or scheduled job | **RabbitMQ** | Balances load across workers (`prefetch`), routing exchanges, TTL retry queues & DLQ |
| High-throughput event streaming, CDC & fan-out to many consumers | **Apache Kafka** | Append-only partitioned log, independent consumer groups, replay, high throughput |
| Real-time two-way chat or live collaboration | **WebSocket** | Full-duplex long-lived socket frames, started with an HTTP Upgrade |
| Live order tracking or AI token streaming from server to client | **Server-Sent Events (SSE)** | One-way push over plain HTTP, with built-in browser `Last-Event-ID` reconnect |
| Third-party payment / SaaS callback (Stripe, GitHub) | **Webhook (HTTPS + HMAC)** | Event-driven external integration with no constant polling |
| End-of-day bank settlement / batch ERP reconciliation | **SFTP + Batch Files** | Standard, audited exchange format (CSV/XML/ISO 20022) that legacy institutions use |

---

## Chapter 13: 20 Senior Backend Developer Interview Questions & Answers

### 1. What is the difference between synchronous and asynchronous communication?
In **synchronous** communication, the caller sends a request and waits for a response before it finishes its step. This ties availability and tail latency together. In **asynchronous** communication, the producer hands a message or event to a broker. It moves on as soon as the broker confirms the message is saved. The work is decoupled in time.

### 2. REST vs gRPC: how do you decide between them?
REST is an HTTP architectural style that uses JSON. It is best for public/browser APIs, simple CRUD, and HTTP caching. gRPC is a binary RPC framework over HTTP/2 with Protobuf schemas. It is ideal for low-latency internal microservice meshes, for teams in many languages that need strict contracts, and for built-in streaming.

### 3. RabbitMQ vs Kafka: why aren''t they interchangeable?
RabbitMQ is a smart **message queue** broker. It routes messages through exchanges into queues and deletes them once they are ACKed. Kafka is a distributed **commit log**. It appends immutable records to partitioned topics and keeps them for days or weeks. Because of this, many independent consumer groups can read and replay offsets at their own pace.

### 4. What happens if a consumer crashes while processing a message?
For critical workloads, auto-commit/auto-ack must be turned off. Then the unacknowledged message, or the uncommitted Kafka offset, is not marked as done. The broker notices the closed connection, or the missed consumer heartbeat/rebalance. It then sends the message again to another healthy consumer instance.

### 5. How do you prevent duplicate message processing?
Combine **at-least-once** delivery with an **idempotent consumer**. Save the incoming `eventId` in a `processed_events` table with a unique key. Do it inside the **same local ACID transaction** as your business table updates (`INSERT ... ON CONFLICT DO NOTHING`). Another option is to use natural unique constraints from the domain (like `UNIQUE(order_id)` on a payment ledger).

### 6. What is idempotency?
It is a property of an operation. If you apply it many times, you get the exact same end state and side effect as applying it once. In distributed systems, idempotency makes retries safe. This works for REST APIs (`Idempotency-Key` headers) and for async message consumers (`eventId` deduplication).

### 7. How do you guarantee reliable event publishing when updating a database?
Avoid dual writes. Use the **Transactional Outbox Pattern**. You save the domain state and an outbox event row in one local ACID database transaction. Then you publish asynchronously, through a polling relay or Debezium CDC.

### 8. What is the Outbox Pattern and what are its two publishing mechanisms?
It stores outgoing domain events in an `outbox_events` SQL table, inside the service''s local database transaction. The events then reach the broker in one of two ways. The first is a **Polling Publisher** (`SELECT ... FOR UPDATE SKIP LOCKED`). The second is **Change Data Capture (CDC)**, for example Debezium reading PostgreSQL WAL logs.

### 9. What is eventual consistency?
It is a consistency model. After a write completes in one service, replicas and downstream services do not show the change right away. But they are guaranteed to reach a consistent state over time, as long as updates stop. For example, an Order moves from `PENDING` to `CONFIRMED` a few milliseconds after Payment & Inventory process their events.

### 10. How do you handle distributed transactions across microservices without 2PC?
Use the **Saga Pattern**. Break the multi-service workflow into local ACID transactions. Each step either emits events or runs under an orchestrator. When a later step fails, you run idempotent **compensating transactions**. These are semantic undos, like `ReleaseInventory` or `RefundPayment`.

### 11. How do Kafka consumer groups work?
A consumer group splits the work across topic partitions. Kafka gives each partition to **exactly one consumer instance** in that group. This is how you scale in parallel. Separate consumer groups (for example, `payment-service` vs `analytics`) keep their own offsets. Each group gets every message in the topic.

### 12. How does Kafka guarantee message ordering?
Kafka guarantees strict FIFO ordering **within a single partition**. Do you want all events for one entity (`orderId` or `accountId`) in strict order? Then use that entity ID as the Kafka message key. Consistent hashing sends all its events to the same partition.

### 13. What happens when a message cannot be processed (poison pill)?
If you retry malformed JSON or invalid business states forever, you block partitions or burn CPU. Instead, send non-retryable errors to a **Dead-Letter Queue (DLQ)** or **Dead-Letter Topic (DLT)**. Do the same for messages that go past the max retry attempts. Add alert monitoring. This way, healthy messages keep moving. Engineers can inspect the bad payloads, fix them, and replay them.

### 14. How do you handle service-to-service timeouts cleanly?
Always set explicit connect timeouts, socket/read timeouts, and **propagated request deadlines** (for example, headers with the remaining budget, or gRPC deadlines). Only retry idempotent operations, and limit the retries. Use exponential backoff + jitter. Then stalled dependencies cannot use up all your upstream threads.

### 15. What is a Circuit Breaker?
It is a stateful resilience proxy (`CLOSED` -> `OPEN` -> `HALF_OPEN`). It watches the downstream error rate and slow-call rate over a sliding window. When failures cross a threshold, it switches to `OPEN`. Then it fails requests right away, without waiting for network timeouts. This gives the failing service room to recover.

### 16. What is the Saga Pattern, and when do you pick Choreography vs Orchestration?
A Saga coordinates multi-service transactions with local commits plus compensating rollbacks. Pick **Choreography** for simple, reactive flows of 2–4 steps with little coupling. Pick **Orchestration** when workflows get complex: 5+ steps, branching, timeouts, or a need to see the state clearly.

### 17. How do you avoid cascading failures across microservices?
Combine four layers. First, **strict timeouts & deadlines**. Second, **Circuit Breakers** (fail fast). Third, **Bulkheads**: give each dependency its own thread pool or semaphores, so one slow downstream cannot starve the others. Fourth, **load shedding / rate limiting** at edge gateways. Also use async decoupling wherever you don''t strictly need a synchronous answer.

### 18. How do you handle message retries without breaking ordering or overloading downstream systems?
First, separate temporary errors from permanent ones. Use exponential backoff with random jitter. Cap the max attempts, then move the message to a DLQ. In RabbitMQ, use TTL delay exchanges + DLX. In Kafka, you have two options. You can pause the consumer briefly for short local retries. Or you can send failed keys to non-blocking retry topics. In that case, check entity versions so you drop old, out-of-order updates.

### 19. When should you choose REST over messaging?
Choose REST when the caller needs an immediate, synchronous confirmation or data. For example, to render a UI or make an authorization decision (`GET /orders/{id}`, `POST /auth/token`, catalog search). Also choose it when you expose clean public or partner HTTP APIs.

### 20. How would you design communication between 10 microservices?
Start by splitting the traffic into two groups. The first group is **queries/commands that need immediate answers**. Use REST at the edge Gateway, and REST or gRPC internally, with timeouts, bulkheads, and circuit breakers. The second group is **cross-domain workflows & notifications**. Use a Kafka event backbone with Transactional Outbox, schema versioning, `correlationId` tracing, idempotent consumers, and DLTs. Avoid shared databases. Keep Sagas separate where you need multi-step rollbacks. Use RabbitMQ or dedicated worker queues for delayed background jobs like email/SMS.

---

## Series Conclusion

Reliable application-to-application communication is not about picking one magic framework. A senior backend architecture picks the right tool for each job. **REST** for clean edge resources. **gRPC** for tight internal contracts and streams. **RabbitMQ** for routed task queues. **Apache Kafka** for durable event backbones. And **Outbox + Idempotency + Sagas + Circuit Breakers** to keep things correct when networks fail, because they always do sooner or later.

Want to read more on this knowledge base? Check out:
- [Java Backend Engineering Handbook](/books/java-backend-handbook)
- [System Design Field Guide](/books/system-design-field-guide)
- [Designing a Distributed Rate Limiter with Redis Lua & Token Buckets](/posts/designing-distributed-rate-limiter)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('august-2026-baseline-monthly-digest', 'August 2026 Baseline monthly digest', 'Read about various happenings with Baseline during August 2026.', 'frontend', '["radar"]', NULL, 'published', '2026-12-04T09:32:23.189Z', '2026-12-04T09:32:23.189Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://web.dev/blog/baseline-digest-aug-2026?hl=en', 'web.dev Engineering', 1, '> [!NOTE]
> **Source:** [web.dev Engineering](https://web.dev/blog/baseline-digest-aug-2026?hl=en) · **Topic:** `Frontend` · **Published:** Sep 28, 2026

## Overview

This digest covers what happened with Baseline during August 2026. Open the full post to see all the updates.

## Key Metadata

- **Focus Area:** Frontend
- **Detected Tags:** `Frontend`
- **Origin Link:** [Read full article on web.dev Engineering](https://web.dev/blog/baseline-digest-aug-2026?hl=en)

## Personal Study Notes

_Write down your key architecture lessons and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('b-tree-vs-lsm-tree-database-internals', 'B-Tree vs LSM-Tree Storage Engines: Write Amplification & Read Latency', 'Comparing page-oriented B+Trees (PostgreSQL, InnoDB) against append-only Log-Structured Merge Trees (RocksDB, Cassandra) with complexity math and write-path diagrams.', 'database', '["database","storage-engine","b-tree","lsm-tree"]', NULL, 'published', '2026-11-16T08:45:00.000Z', '2026-11-18T12:00:00.000Z', 2, '["Diagram","Math","Code"]', 0, NULL, NULL, 'en', NULL, NULL, NULL, 0, 'Almost every OLTP database storage engine belongs to one of two families. The first is **in-place update B-Trees** (PostgreSQL, MySQL InnoDB). The second is **append-only Log-Structured Merge (LSM) Trees** (RocksDB, Pebble, Cassandra). Pick the wrong one, and you get unpredictable tail latency or extra SSD wear.

## Asymptotic Read & Write Complexity

Take a dataset of $N$ keys. Each page or block holds $B$ entries. The LSM tree has a size ratio $T$ between levels, and it has $L = \lceil \log_T(N / M) \rceil$ levels. Here $M$ is the size of the memory buffer. Then the point read costs look like this:

$$
\text{B-Tree Point Read} = O(\log_B N), \qquad \text{LSM Point Read (without Bloom Filter)} = O\left(\log_T \frac{N}{M} \cdot \log_B N\right)
$$

Now add **Bloom filters** to each SSTable, using $k$ bits per key. A Bloom filter tells you quickly if a key is *not* in a file. The chance of a wasted disk seek drops to the false-positive rate $p \approx e^{-k (\ln 2)^2}$. So in practice, a point read needs close to $O(1)$ SSTable checks.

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

Every write is appended to the Write-Ahead Log (WAL) on disk and added to an in-memory MemTable. Both steps are sequential. So LSM engines turn random writes into sequential disk I/O.

## Architectural Trade-Off Matrix

| Metric | B+Tree (PostgreSQL / InnoDB) | LSM-Tree (RocksDB / Cassandra) |
| :--- | :--- | :--- |
| Write pattern | Random overwrites of 4KB to 16KB pages, plus WAL | Sequential WAL, plus MemTable flush |
| Read predictability | High (tree height is bounded, e.g. 3 to 4 hops) | Varies if you have no Bloom filters or cache |
| Space amplification | Page fragmentation (about 30 to 50% overhead) | Lower, because sorted SSTables are dense |
| Background work | Page splits and vacuum / purge | Compaction (spikes in CPU and disk bandwidth) |

```sql
-- Observing B-Tree index depth and buffer cache hits in PostgreSQL
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, email, created_at
FROM users
WHERE email = ''engineer@folio.dev'';
```

> [!TIP]
> Is your workload write-heavy, like time-series telemetry or append-only event ingestion? Then LSM-Trees are a great fit. Do you need steady point-read latency, rich secondary indexes, and predictable range scans under heavy concurrency? Then B+Trees are still hard to beat.
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('backend-part-1-api-design-pagination-versioning', 'Backend Engineering Essentials (Part 1): API Design, Cursor Pagination & Versioning', 'Applying the Google Cloud API Design Guide: resource modeling, opaque cursor pagination, RFC 9457 ProblemDetail errors, and safe API versioning.', 'backend', '["api-design","rest","pagination","google-api-guide"]', NULL, 'published', '2026-12-03T10:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Backend Engineering Essentials', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Follow **Google''s API Design Guide**. Model your nouns as a resource hierarchy (`/v1/customers/{id}/orders`). For large feeds, paginate with opaque `pageToken` cursors, not `OFFSET`. And return structured RFC 9457 error objects.

## Resource-Oriented Design & Standard Methods

- **Resources over RPC Verbs**: Use `POST /v1/orders` and `POST /v1/orders/{id}:cancel`, not `/createOrder` or `/doCancelOrder`. Only add a custom method like `:cancel` when standard CRUD doesn''t fit well.
- **Consistent Envelopes & RFC 9457 Errors**: Never return random string errors that look different each time. Use Spring Boot `ProblemDetail` instead. It gives you `type`, `title`, `status`, `detail`, `instance`, plus field errors.

```mermaid
flowchart LR
    Req["GET /v1/orders?pageSize=20&pageToken=eyJ..."] --> Decode["Decode Base64 Keyset Cursor"]
    Decode --> SQL["Keyset SQL: WHERE (created_at, id) < (?, ?) LIMIT 21"]
    SQL --> Page["Return 20 items + nextPageToken"]
```

## Cursor (`pageToken`) vs Offset Pagination

Why do we prefer cursors? Here is the comparison.

| Aspect | Offset (`?page=500&size=20`) | Cursor (`?pageToken=...&pageSize=20`) |
| :--- | :--- | :--- |
| **Deep page latency** | Gets slower as you go deeper ($O(N)$ rows scanned and skipped) | Always one index seek ($O(\log N)$) |
| **Live inserts/deletes** | Rows get duplicated or skipped between pages | The keyset position stays stable |
| **Random page jump** | Easy (`Jump to Page 42`) | Only next/previous moves |

```json
{
  "items": [{ "orderId": "ord_91", "totalCents": 4900 }],
  "nextPageToken": "MjAyNi0xMi0wNFQxMDowMDowMFp8b3JkXzkx"
}
```

## Safe API Versioning & Evolution

- **Additive changes are backward-compatible**: You can add optional response fields or optional request fields. Old clients keep working, so you never need a `/v2/` bump for this.
- **Breaking changes** need a new major version prefix (`/v2/orders`). Renaming or removing fields counts as breaking. So does making validation stricter. Send clear deprecation headers (`Sunset`, `Deprecation`) so clients know what is coming.

## Recommended Sources

- [Google Cloud API Design Guide](https://cloud.google.com/apis/design)
- [RFC 9457 — Problem Details for HTTP APIs](https://www.rfc-editor.org/rfc/rfc9457)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('backend-part-2-auth-sessions-jwt-oauth2-owasp', 'Backend Engineering Essentials (Part 2): AuthN, Sessions vs JWT, OAuth 2.0 & OWASP Top 10', 'Choosing stateful Redis sessions vs stateless JWTs, OAuth 2.0 PKCE flow, and mitigating the top OWASP API Security flaws (BOLA, mass assignment, rate limits).', 'backend', '["authentication","jwt","oauth2","owasp","security"]', NULL, 'published', '2026-12-03T10:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Backend Engineering Essentials', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** For auth, use **short-lived JWTs (5 to 15 minutes) + rotating HttpOnly Refresh Tokens**. Opaque sessions in Redis also work. Then, on every endpoint, check **object-level ownership (`ownerId == callerId`)**. This stops the #1 OWASP API bug: **BOLA**.

## Sessions vs JWTs

Both approaches work. They make different trade-offs.

| Dimension | Stateful Server Session (Redis) | Stateless Signed JWT (`RS256` / `ES256`) |
| :--- | :--- | :--- |
| **Instant Revocation** | Right away (`DEL session:xyz`) | Hard until `exp` passes (so keep `exp` short!) |
| **Microservice Verification** | Each service calls the auth service or Redis store | Each service checks the signature locally (works offline) |
| **Payload Size** | A tiny cookie with an opaque ID | A bigger `Authorization: Bearer ...` header |

```mermaid
flowchart LR
    Client["Browser / Mobile App"] -->|"1. Auth Code + PKCE Challenge"| Auth["Identity Provider (OIDC)"]
    Auth -->|"2. Short Access JWT + Refresh Token"| Client
    Client -->|"3. Bearer JWT"| API["Resource API (Verify Sig + Check BOLA Owner)"]
```

## OWASP API Security Top 10 Essentials

1. **API1: Broken Object Level Authorization (BOLA / IDOR)**: A valid JWT is not enough to trust `GET /orders/{orderId}`! The token says who the user is. It does not say they own this order. Always enforce `WHERE id = :orderId AND customer_id = :authenticatedUserId`.
2. **API3: Broken Object Property Authorization (Mass Assignment)**: Never bind JPA `@Entity` classes directly to `@RequestBody`. Bind explicit DTO `record`s that hold only the allowed fields. Fields like `role` or `isAdmin` must stay out!
3. **API4: Unrestricted Resource Consumption**: Put limits on request payload size. Cap the pagination `pageSize` (`<= 100`). And enforce rate limiting (see [Designing a Distributed Rate Limiter](/posts/designing-distributed-rate-limiter)).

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
> **TL;DR:** For relational backends, **Cache-Aside** is the safest default pattern. You read Redis first. On a miss, you load the data from the DB. You write it back with a **jittered TTL** (a TTL with a small random extra). And for hot keys, you merge concurrent misses into one DB call, so you avoid a cache stampede.

## Caching Strategies Compared

| Strategy | Read Path | Write Path | Risk / Sweet Spot |
| :--- | :--- | :--- | :--- |
| **Cache-Aside (Lazy)** | Check Redis, go to DB on a miss, then set a TTL | Write the DB, then `DEL` the cache key | Best default; data can be stale for a short time during concurrent writes |
| **Write-Through** | Read Redis | Write Redis and DB together, synchronously | Cache stays fresh; writes are slower |
| **Write-Behind (Back)** | Read Redis | Write Redis, then batch writes to the DB async | Very fast writes, but **you can lose data** if Redis crashes |

```mermaid
flowchart LR
    Read["GET Product"] --> Hit{"Redis Hit?"}
    Hit -- Yes --> Fast["Return < 1ms"]
    Hit -- No --> Lock["Singleflight / Coalesce Miss"]
    Lock --> DB[("Query PostgreSQL")]
    DB --> Set["SET key + Base TTL + Random Jitter"]
```

## Three Classic Cache Failure Modes & Fixes

1. **Cache Stampede (Thundering Herd)**: Many keys expire at the same moment, and all requests hit the DB at once. To fix this, add `10–20%` random jitter to your TTLs (`ttl + random(0, 60s)`). Also merge concurrent misses for the same key into one load.
2. **Cache Penetration (Non-Existent IDs)**: Requests ask for IDs that do not exist, so the cache never helps. Cache these misses as a negative marker (`"__NULL__"`) with a short `30s` TTL. Or check a Bloom Filter first. Either way, bad IDs don''t hammer Postgres.
3. **Eviction Policy**: Set Redis `maxmemory-policy allkeys-lru` (or `volatile-lru`). Then Redis evicts old keys when memory fills up, instead of crashing with OOM.

Want distributed rate limiting with Redis Lua Token Buckets? Check out [Designing a Distributed Rate Limiter](/posts/designing-distributed-rate-limiter) and [System Design Field Guide](/books/system-design-field-guide).

## Recommended Sources

- [Redis Official Docs — Caching Patterns & Eviction](https://redis.io/docs/latest/develop/use/patterns/)
- [Baeldung — Spring Boot Cache with Redis](https://www.baeldung.com/spring-boot-redis-cache)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('backend-part-4-background-jobs-scheduling-graceful-shutdown', 'Backend Engineering Essentials (Part 4): Background Jobs, Distributed Cron & Graceful Shutdown', 'Preventing duplicate cron runs across Kubernetes replicas with ShedLock and draining in-flight HTTP/Kafka work cleanly on SIGTERM.', 'backend', '["background-jobs","shedlock","graceful-shutdown","spring-boot"]', NULL, 'published', '2026-12-03T10:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Backend Engineering Essentials', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** When you scale to $N$ backend pods, a plain `@Scheduled` job runs **$N$ times at the same time**. Protect these jobs with a distributed lock (**ShedLock**). Also turn on **graceful shutdown**, so Kubernetes rolling deploys never drop requests that are still in progress.

## Distributed Scheduling with ShedLock

Say you run 5 pods of `BillingService` with `@Scheduled(cron = "0 0 2 * * *")`. At 2:00 AM, all 5 pods generate invoices! **ShedLock** fixes this. It grabs an atomic lease row in PostgreSQL or Redis, so exactly one pod runs the job:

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

A sudden `SIGKILL` cuts off HTTP responses and database transactions in the middle. To avoid this, turn on graceful draining in `application.yml`. Then match it with the Kubernetes `terminationGracePeriodSeconds` setting:

```yaml
server:
  shutdown: graceful
spring:
  lifecycle:
    timeout-per-shutdown-phase: 25s
```

## Key Pitfalls & Takeaways

- Set `terminationGracePeriodSeconds` in your Kubernetes Pod spec a bit **higher** (for example, `35s`) than Spring''s `timeout-per-shutdown-phase` (`25s`). This gives Spring time to finish before Kubernetes kills the pod.
- Add a short `preStop: sleep 5` hook. It gives `kube-proxy` and the Ingress time to stop sending new traffic before the server closes its sockets.

## Recommended Sources

- [Spring Boot Reference — Graceful Shutdown](https://docs.spring.io/spring-boot/reference/web/graceful-shutdown.html)
- [ShedLock GitHub Documentation](https://github.com/lukas-krecan/ShedLock)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('beyond-cpu-utilization-using-psi-to-diagnose-kubernetes-resource-contention', 'Beyond CPU Utilization: Using PSI to Diagnose Kubernetes Resource Contention', 'I work on latency-sensitive AI inference services, where understanding why
requests slow down matters. CPU utilization is one of the first things I check
when investigating perform', 'devops', '["radar"]', NULL, 'published', '2026-12-04T08:37:57.088Z', '2026-12-04T08:37:57.088Z', 2, '[]', 0, NULL, NULL, 'en', NULL, 'https://kubernetes.io/blog/2026/12/01/using-psi-to-diagnose-kubernetes-resource-contention/', 'Kubernetes Blog', 1, '> [!NOTE]
> **Source:** [Kubernetes Blog](https://kubernetes.io/blog/2026/12/01/using-psi-to-diagnose-kubernetes-resource-contention/) · **Topic:** `DevOps` · **Published:** Dec 2, 2026

## Overview

The author works on AI inference services where latency matters a lot. So they need to understand why requests slow down. CPU utilization is one of the first things they check when they look into performance issues. But CPU utilization has a blind spot. It does not tell you if workloads are *waiting* for CPU time.

That gap made the author interested in Linux Pressure Stall Information (PSI). Here''s the thing. A node can be fully used with two tasks running on two CPUs. It can also be fully used with six tasks fighting over those same two CPUs. CPU utilization looks about the same in both cases. But the amount of waiting can be very different.

PSI measures that waiting. Kubernetes exposes PSI through the kubelet. The metrics are stable from Kubernetes v1.36.

The author wanted to see the difference first-hand. So they ran the same workload in two setups, on a Kubernetes node limited to two CPUs. In both runs, kubectl top showed the node using 2001m of CPU. That means both CPUs were fully busy (the source preview is cut off at this point).

## Key Metadata

- **Focus Area:** DevOps
- **Detected Tags:** `DevOps`
- **Origin Link:** [Read full article on Kubernetes Blog](https://kubernetes.io/blog/2026/12/01/using-psi-to-diagnose-kubernetes-resource-contention/)

## Personal Study Notes

_Write down your key architecture lessons and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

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

Data contracts are a way to describe what a dataset contains and what it guarantees. In this article, Simon Harrer and Arif Wider explain in detail what data contracts are and how to use them.

Their idea is to take practices from API design and apply them to data. You treat datasets as services that provide data, like data products. Then you define their interfaces as clearly as you can.

This makes large data landscapes much more robust. It also gives both people and AI agents clear, trustworthy metadata. With it, they can work with data on their own. That is why more and more companies are using data contracts.

 more…

## Key Metadata

- **Focus Area:** System Design
- **Detected Tags:** `System Design`
- **Origin Link:** [Read full article on Martin Fowler](https://martinfowler.com/articles/data-contracts.html)

## Personal Study Notes

_Write down your key architecture lessons and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('database-part-1-relational-modeling-normalization-indexing', 'Database Engineering Fundamentals (Part 1): Modeling, Normalization & Indexing', 'Balancing 3NF normalization vs selective denormalization, composite index leftmost-prefix rules, and PostgreSQL B-Tree, GIN, GiST & BRIN indexes.', 'database', '["postgresql","indexing","b-tree","sql","schema-design"]', NULL, 'published', '2026-12-03T07:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Database Engineering Fundamentals', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Normalize your OLTP write tables (3NF) to avoid update anomalies. In composite indexes, put **equality columns before range columns**. And pick the PostgreSQL index type (B-Tree, GIN, GiST, or BRIN) that matches how you read the data.

## Normalization vs Selective Denormalization

- **3NF Normalization** removes duplicate state. Each attribute of an entity depends only on its primary key. Keep your OLTP transactional tables normalized.
- **Selective Denormalization** means you store some derived data on purpose, like `order_total_cents` or read-model snapshots. This makes read-heavy dashboards faster, because they skip multi-table joins. The cost is that you must keep these copies in sync on every update.

## PostgreSQL Index Types

| Index Type | Best For | Example Query |
| :--- | :--- | :--- |
| **B-Tree** (default) | Equality, ranges, sorting | `WHERE tenant_id = $1 AND created_at >= $2 ORDER BY created_at` |
| **GIN** | Values with many elements (`JSONB`, arrays, full-text `tsvector`) | `WHERE tags @> ARRAY[''java'']` |
| **GiST** | Geospatial (`PostGIS`), overlapping date or number ranges | `WHERE availability && daterange($1, $2)` |
| **BRIN** | Huge append-only tables where values follow the physical disk order | `WHERE logged_at > now() - interval ''1 day''` on 1B+ rows |

```mermaid
flowchart LR
    Idx["Composite Index (tenant_id, status, created_at)"] --> Eq["1. Equality Filters First (tenant_id, status)"]
    Eq --> Range["2. Range / Sort Column Last (created_at > X)"]
    Range --> Cover["3. INCLUDE (total_cents) -> Index-Only Scan"]
```

## Composite Index Leftmost-Prefix Rule

Take this index: `CREATE INDEX idx_orders ON orders (tenant_id, status, created_at DESC) INCLUDE (total_cents)`. It works well for queries that filter on `(tenant_id)` or on `(tenant_id, status)`. It does **not** help queries that filter only on `created_at`. The index is sorted by the leftmost column first, so you can only use it from the left.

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
> **TL;DR:** In PostgreSQL, readers never block writers, and writers never block readers. This works thanks to **MVCC** snapshots (row versions tracked with `xmin`/`xmax`). Your job is to pick the isolation level (`Read Committed`, `Repeatable Read`, `Serializable`) that protects your business rules.

## SQL Isolation Levels & Read Anomalies

| Isolation Level | Dirty Read | Non-Repeatable Read | Phantom Read | PostgreSQL Behavior |
| :--- | :--- | :--- | :--- | :--- |
| **Read Committed** (Postgres default) | Prevented | Possible | Possible | Takes a fresh snapshot for each **SQL statement** |
| **Repeatable Read** | Prevented | Prevented | Prevented (in Postgres!) | Uses one snapshot for the whole **transaction**; fails on concurrent write conflicts (`40001`) |
| **Serializable** | Prevented | Prevented | Prevented | Uses Serializable Snapshot Isolation (SSI); you must retry on a serialization error |

```mermaid
flowchart LR
    Tx1["TX 100: UPDATE balance = 500"] --> Old["Tuple v1 (xmin=80, xmax=100 -> Dead after commit)"]
    Tx1 --> New["Tuple v2 (xmin=100, xmax=NULL -> Visible to new TX)"]
    Old -->|Reclaimed later| Vacuum["Autovacuum Cleans Dead Tuples"]
```

## Inside PostgreSQL MVCC & `VACUUM`

PostgreSQL does not overwrite rows in place. Instead, it stamps each physical row version (a tuple) with two IDs. `xmin` is the ID of the transaction that created it. `xmax` is the ID of the transaction that deleted or updated it. So an `UPDATE` does two things. It marks the old tuple with `xmax = current_txid`, and it writes a brand-new tuple!

- **Why `VACUUM` matters**: Without **Autovacuum**, dead tuple versions pile up. We call this "table bloat". It slows down sequential scans. It also puts you at risk of transaction ID wraparound.
- **Avoid Lost Updates in `Read Committed`**: Never read `balance` in Java, add `$10`, and then run `UPDATE SET balance = :newVal`. Two transactions can do this at the same time, and one update gets lost. Use atomic SQL (`SET balance = balance + 10`) or `SELECT ... FOR UPDATE` instead!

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
> **TL;DR:** Never guess why a SQL query is slow. Run `EXPLAIN (ANALYZE, BUFFERS)`. Compare the estimated row counts with the actual ones. Look for `Seq Scan`s you did not expect. And replace `OFFSET 100000` with **keyset (cursor) pagination**.

## Reading `EXPLAIN (ANALYZE, BUFFERS)`

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, status, total_cents
FROM orders
WHERE customer_id = ''a4f1...''
ORDER BY created_at DESC
LIMIT 20;
```

Here is what senior engineers check first:
1. **Estimated vs Actual Rows**: Are the `rows=` estimates far off? That usually means table statistics are stale (run `ANALYZE orders;`). Or some columns are correlated, and you need extended statistics with `CREATE STATISTICS`.
2. **Buffers (`shared hit` vs `read`)**: `hit` means the data came from RAM (shared buffers). `read` means it came from cold disk I/O.
3. **Scan & Join Operators**:
   - From fastest to slowest: **Index Only Scan** > **Index Scan** > **Bitmap Index Scan** > **Seq Scan**. A Seq Scan is only good on tiny tables, or when you read more than 15 to 20% of the rows.
   - **Nested Loop** wins when the outer input is small and the inner side has an index for lookups. **Hash Join** wins for large joins on unsorted data. **Merge Join** wins when both sides are already sorted.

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

- **Non-Sargable Bug**: A filter like `WHERE DATE(created_at) = ''2026-12-04''` turns off your B-Tree index! The function wraps the column, so Postgres can''t use the index. Rewrite it as a range: `WHERE created_at >= ''2026-12-04'' AND created_at < ''2026-12-05''`.
- **Keyset Pagination ($O(\log n)$)**: With `OFFSET 50000`, Postgres must read and throw away 50,000 rows on every call. Use a tuple cursor instead:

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
> **TL;DR:** Use up every other option **before** you shard: indexing, connection pooling (PgBouncer), caching, and read replicas. Know the difference between two terms. Partitioning splits a huge table inside one node. Sharding splits data horizontally across separate machines.

## Scaling Ladder: Don''t Shard Too Early

1. **Read Replicas (Leader-Follower Replication)**: The leader streams WAL changes to the replicas. This takes read-heavy work, like analytics and feeds, off the leader. Watch out for **replication lag**. When a user must see their own recent writes, send that read back to the leader!
2. **Table Partitioning (Single Instance)**: Split a 500M-row table by month in a declarative way (`PARTITION BY RANGE (created_at)`). Queries skip partitions they don''t need (this is called pruning). And removing an old month becomes an instant metadata drop, not a slow `DELETE`.
3. **Horizontal Sharding (Multi-Node)**: Spread rows across separate shards using a shard key with many distinct values (`tenant_id`, `user_id`). This keeps each transactional query on a single shard. So you avoid cross-shard JOINs and 2PC (two-phase commit).

```mermaid
flowchart LR
    Step1["1. Query Tuning + Indexes"] --> Step2["2. PgBouncer Pool + Redis Cache"]
    Step2 --> Step3["3. Read Replicas + Table Partitioning"]
    Step3 -->|"Only if single primary write ceiling hit"| Step4["4. Horizontal Sharding by Tenant/User Key"]
```

## Choosing SQL vs NoSQL Objectively

Pick the store based on your workload, not on trends.

| Workload Profile | Recommended Store | Why |
| :--- | :--- | :--- |
| Financial ledgers, orders, relational rules that must hold | **PostgreSQL / MySQL** | Full ACID, constraints, rich joins, and `JSONB` for hybrid data |
| Caching under 1 ms, rate limits, leaderboards | **Redis** | Atomic in-memory structures, sorted sets, Lua |
| High-write IoT or time-series logs across regions | **Cassandra / ScyllaDB** | High write throughput from a masterless LSM design, plus tunable quorum |
| Flexible catalog documents, high read scale | **MongoDB / DynamoDB** | Predictable scaling through key-value or document partitions |

## Recommended Sources

- [PostgreSQL Docs — Table Partitioning & Replication](https://www.postgresql.org/docs/current/ddl-partitioning.html)
- [System Design Primer — Sharding & Database Scaling](https://github.com/donnemartin/system-design-primer)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('designing-distributed-rate-limiter', 'Designing a Distributed Rate Limiter with Redis Lua & Token Buckets', 'How to protect multi-region APIs from traffic bursts and race conditions. We use atomic Redis Lua scripts, sliding windows, and fail-open circuit breakers.', 'backend', '["redis","rate-limiting","distributed-systems","java"]', '/api/media/images/system-architecture-sample.svg', 'published', '2026-11-28T09:00:00.000Z', '2026-12-01T10:30:00.000Z', 3, '["Diagram","Code"]', 1, NULL, NULL, 'en', NULL, NULL, NULL, 0, 'Rate limiting looks simple on one server. You keep an in-memory counter for each IP or API key. Then you reject requests above the limit. But now imagine traffic spread across dozens of API gateway pods behind a load balancer. Each pod has its own local counter, so the counts drift apart. And if you try a naive `GET` and then a `SET` in Redis, you get race conditions.

![Distributed API Gateway and Redis Topology](/api/media/images/system-architecture-sample.svg)

## Why Naive Read-Modify-Write Breaks Under Concurrency

Say two gateway pods read `remaining = 1` in the exact same millisecond. Both pods allow the request. Both decrement the value to `0`. So two requests got through when only one should have. During load spikes, one key can easily go 5 to 10 times over its quota.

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

Here''s the fix. Redis runs Lua scripts atomically, on a single thread. No other command can run in the middle of your script. We also compute the token refill inside Lua with `redis.call(''TIME'')`. This way, every gateway pod uses the same clock source. There is no clock skew between pods.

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
> Never let a Redis timeout become a global outage for every customer. A rate limiter is defensive infrastructure. When Redis latency goes over your budget (for example, `> 15ms`), fail open. That means you let the request through. Log an alert, and fall back to a generous local limiter on each pod.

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
> Return the standard `RateLimit-Limit`, `RateLimit-Remaining`, and `Retry-After` headers. Well-behaved SDK clients can then back off cleanly. They won''t keep hammering your edge.
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('devops-part-1-linux-containers-docker-internals', 'DevOps & SRE Playbook (Part 1): Linux Containers & Multi-Stage Dockerfiles', 'How Linux namespaces, cgroups, and OverlayFS power Docker containers, plus lean multi-stage Java/Node builds running as non-root.', 'devops', '["docker","containers","linux","security"]', NULL, 'published', '2026-12-03T04:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'DevOps & SRE Playbook', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Containers are not mini-VMs. They are isolated Linux processes. Three things power them: **namespaces** (what a process can see), **cgroups** (how much CPU and RAM it can use), and **OverlayFS** layered images.

## What Actually Makes a Container?

A Virtual Machine runs a full guest OS kernel on top of a hypervisor. Containers are different. They all share the host Linux kernel. Here is what keeps them apart:
- **Linux Namespaces** control what each process can see (`PID`, `NET`, `MNT`, `IPC`, `UTS`, `USER`).
- **Control Groups (cgroups v2)** set hard limits on resources (`memory.max`, CPU quotas).
- **OverlayFS (Union Filesystem)** stacks read-only image layers that never change. On top sits one thin writable layer for the container.

```mermaid
flowchart LR
    Code["Source + Maven/NPM"] --> Stage1["Stage 1: Builder Image (JDK / Toolchain)"]
    Stage1 -->|"Copy compiled JAR only"| Stage2["Stage 2: Distroless / JRE Alpine Runtime"]
    Stage2 --> User["Run as Non-Root UID 1001"]
```

## Production Multi-Stage Dockerfile (Java Spring Boot)

Put the dependency layers before your application bytecode. Dependencies change less often, so CI builds can reuse the cached layers. Also, leave compilers and shells out of the final image:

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

- **Never run as `root` inside containers**: Use `USER nonroot` (or a UID of `1000+`). If someone escapes the container, this limits the damage (the blast radius).
- **Keep `.dockerignore` clean**: Leave out `.git`, `node_modules`, and `target/`. This keeps the build context small.
- **Avoid `:latest` tags**: Pin exact base image digests or version tags. Then your builds are reproducible, and rollbacks are safe.

## Recommended Sources

- [Docker Docs — Multi-Stage Builds & Best Practices](https://docs.docker.com/build/building/multi-stage/)
- [GoogleContainerTools — Distroless Images](https://github.com/GoogleContainerTools/distroless)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('devops-part-2-cicd-gitops-zero-downtime-deployments', 'DevOps & SRE Playbook (Part 2): CI/CD, GitOps & Zero-Downtime Deployments', 'How to build fast CI/CD pipelines, use pull-based GitOps with Argo CD, and pick between Rolling, Blue/Green, and Canary deployments.', 'devops', '["cicd","gitops","canary","argo-cd"]', NULL, 'published', '2026-12-03T04:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'DevOps & SRE Playbook', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Keep CI fast: lint, run unit and Testcontainers tests, and build an immutable image tag. Let **GitOps** pull the desired state into Kubernetes. Then roll out safely with Rolling, Blue/Green, or Canary releases.

## CI vs CD & Push vs GitOps Pull

1. **Continuous Integration (CI)**: Every commit runs static checks, unit and integration tests, and vulnerability scans. Then it publishes an immutable artifact tagged with the Git SHA (`app:a1b2c3d`).
2. **GitOps (Pull-Based CD)**: You do not give GitHub Actions direct cluster-admin credentials to run `kubectl apply`. Instead, a controller inside the cluster (**Argo CD** or **Flux**) watches a Git repo with your manifests. When the cluster drifts from Git, it fixes the drift on its own.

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
| **Rolling Update** | Replaces pods step by step | Medium (roll the old pods back) | Low (1 extra surge pod) | Standard stateless microservices |
| **Blue / Green** | Instant flip at the router or LB | Instant (flip the LB back) | High (2× capacity for a short time) | Strict instant cutover, or a DB compatibility check |
| **Canary** | 5% -> 25% -> 100%, based on metrics | Fast (stop the traffic weight) | Low–Medium (ingress or mesh) | High-risk APIs where you watch error and latency SLOs |

## Key Pitfalls & Takeaways

- **Backward-Compatible DB Migrations**: In a Rolling or Canary deployment, v1 and v2 run at the same time. Always use the **Expand-and-Contract** pattern. First add a nullable column. Then deploy v2. Then backfill the data. Drop the old column later.

## Recommended Sources

- [Argo CD Docs — GitOps Principles](https://argo-cd.readthedocs.io/en/stable/)
- [Kubernetes Docs — Deployments & Rolling Updates](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('devops-part-3-observability-logs-metrics-traces-otel', 'DevOps & SRE Playbook (Part 3): Observability (Logs, Metrics, Traces & OpenTelemetry)', 'How to connect structured JSON logs, Prometheus RED metrics, and distributed traces using W3C Trace Context and the OpenTelemetry Collector.', 'devops', '["observability","opentelemetry","prometheus","tracing"]', NULL, 'published', '2026-12-03T04:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'DevOps & SRE Playbook', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** **Metrics** tell you *something is broken*. **Traces** tell you *where the latency or errors happen across hops*. **Logs** tell you *why*. **OpenTelemetry** and a shared `traceId` tie all three together.

## The Three Pillars of Observability

| Pillar | What It Captures | Best Metric Pattern | Storage / Tooling |
| :--- | :--- | :--- | :--- |
| **Metrics** | Cheap numbers, aggregated over time (time series) | **RED** (**R**ate, **E**rrors, **D**uration) & **USE** | Prometheus, VictoriaMetrics, Grafana |
| **Traces** | Spans for one request, end to end, across services | Pass the W3C `traceparent` header along | Jaeger, Grafana Tempo |
| **Logs** | Detailed, structured JSON events | Always attach `traceId` & `spanId` | Loki, OpenSearch / Elasticsearch |

```mermaid
flowchart LR
    SvcA["Service A (OTel SDK / Agent)"] -->|OTLP| Coll["OpenTelemetry Collector"]
    SvcB["Service B (Propagated traceparent)"] -->|OTLP| Coll
    Coll --> Prom["Metrics -> Prometheus"]
    Coll --> Tempo["Traces -> Tempo / Jaeger"]
    Coll --> Loki["Logs -> Loki"]
```

## Cardinality Trap & Sampling

- **Never put unbounded IDs (`userId`, `orderId`, `requestId`) into Prometheus metric labels.** Here''s why. Every unique label value creates a new time series. These are high-cardinality labels (labels with very many possible values). They make time-series memory explode, and Prometheus crashes. Put high-cardinality IDs in **Logs** and **Trace span attributes** instead.
- **Trace Sampling**: At high QPS, you cannot keep every trace. Use head-based or tail-based sampling in the OTel Collector. A good setup keeps a `5%` baseline, plus `100%` of errors and slow requests (>1s).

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
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('devops-part-4-google-sre-sli-slo-error-budgets', 'DevOps & SRE Playbook (Part 4): Google SRE (SLIs, SLOs, Error Budgets & Postmortems)', 'How to use Google''s Site Reliability Engineering framework: define SLIs and SLOs, manage error budgets, set burn-rate alerts, and run blameless postmortems.', 'devops', '["sre","sli","slo","error-budget","google-sre"]', NULL, 'published', '2026-12-03T04:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'DevOps & SRE Playbook', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Perfection costs too much. Define **SLIs** that measure what users feel. Set realistic **SLOs** (like 99.9%). Then use the rest, the **Error Budget** ($100\% - \text{SLO}$), to balance shipping speed against reliability work.

## Google SRE Core Vocabulary

- **SLI (Service Level Indicator)**: A number you measure. It is the ratio of good events to all valid events. For example: the percentage of HTTP requests that return `< 500` in under `300ms`.
- **SLO (Service Level Objective)**: The target percentage over a rolling window. For example: `99.9%` over 30 days.
- **SLA (Service Level Agreement)**: The legal or business contract, with financial penalties if you miss it. Always make your internal target stricter (`SLO 99.95%`) than the external one (`SLA 99.9%`). This way you react before you break the contract.
- **Error Budget**: $100\% - \text{SLO}$. Say you have a 30-day $99.9\%$ SLO. Your error budget is **$0.1\%$**. That is about $\approx 43.2$ minutes of full downtime, or $0.1\%$ of requests failing.

```mermaid
flowchart LR
    SLI["Measure SLI (Good / Total Requests)"] --> Budget{"Error Budget Healthy?"}
    Budget -- "Yes (Remaining > 0)" --> Ship["Ship Features Fast"]
    Budget -- "No (Burn Rate Spike / Exhausted)" --> Freeze["Freeze Releases -> Fix Reliability"]
```

## Multi-Window Burn-Rate Alerting

If you page engineers every time CPU hits 80%, they get alert fatigue. They start to ignore alerts. Instead, page **only when the Error Budget is burning fast**:
- **Fast burn (page right away)**: You use 2% of the 30-day budget in 1 hour. That is a `14.4×` burn rate.
- **Slow burn (Slack message or ticket)**: You use 5% of the budget over 6 hours.

## Blameless Postmortems

After a P1 outage, Google SRE says to run **blameless postmortems**. You assume engineers acted on the best information they had at the time. Your action items focus on **systemic safeguards**, like missing timeouts, missing Canary checks, or no rate limits. You never blame a person.

## Recommended Sources

- [Google SRE Book — Service Level Objectives](https://sre.google/sre-book/service-level-objectives/)
- [Google SRE Workbook — Alerting on SLOs](https://sre.google/workbook/alerting-on-slos/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ds-part-1-arrays-strings-hashmaps', 'Data Structures Mastery (Part 1): Arrays, Strings, Hash Maps & Prefix Sums', 'Contiguous memory, how dynamic arrays resize, how hash collisions work, and O(1) prefix-sum lookups, all mapped to classic LeetCode patterns.', 'data-structures', '["arrays","hash-map","prefix-sum","leetcode","java"]', NULL, 'published', '2026-12-03T01:00:00.000Z', '2026-12-04T13:30:00.000Z', 3, '["Diagram","Code"]', 0, 'Data Structures Mastery', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Arrays give you $O(1)$ index access that is friendly to the CPU cache. Hash Maps spend extra memory to get $O(1)$ average key lookup. Prefix Sums turn repeated range-sum queries from $O(n)$ into $O(1)$.

## Memory Layout & Access Intuition

Arrays store elements next to each other in memory (contiguous memory). So when the CPU loads one element, its prefetch line pulls in the neighbors too. A random read is `O(1)`. Dynamic arrays (`ArrayList` in Java) double their capacity when they run out of room. This gives you **amortized $O(1)$** appends, meaning $O(1)$ on average over many appends. Hash Maps hash each key to a bucket index. Two keys can land in the same bucket. This is a collision. You handle it with chaining (linked lists or red-black trees in Java''s `HashMap`) or with open addressing.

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
| **Static / Dynamic Array** | $O(1)$ by index | $O(1)$ amortized at the end; $O(n)$ in the middle | $O(n)$ | Fast CPU cache; shifting items in the middle is costly |
| **String (`StringBuilder`)** | $O(1)$ charAt | $O(1)$ amortized append | $O(n)$ | Java `String` is immutable, so never concat in loops |
| **Hash Map / Hash Set** | $O(1)$ avg ($O(n)$ worst) | $O(1)$ avg | $O(1)$ avg | Keys have no order; extra memory for the load factor (`0.75`) |
| **Prefix Sum Array** | $O(1)$ range query | $O(n)$ build | — | Only for static arrays (use a Fenwick or Segment Tree if the data changes) |

## Practical Java Pattern: Prefix Sum + Hash Map

Let''s count the subarrays that sum to $k$. Nested loops take $O(n^2)$ time. We can do it in $O(n)$ instead. The trick is the identity `prefix[j] - prefix[i] == k`:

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

- **Pitfall:** If you use `+` on a Java `String` inside a loop, you create $O(n^2)$ temporary allocations. Use `StringBuilder` instead.
- **LeetCode / NeetCode Classics:** *Two Sum*, *Contains Duplicate*, *Group Anagrams*, *Product of Array Except Self*, *Subarray Sum Equals K*, *Longest Consecutive Sequence*.

## Recommended Sources

- [GeeksforGeeks — Array & Hashing Tutorials](https://www.geeksforgeeks.org/array-data-structure/)
- [LeetCode — Arrays & Hashing Problem Set](https://leetcode.com/problemset/)
- [NeetCode Roadmap](https://neetcode.io/roadmap)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ds-part-2-linked-lists-stacks-queues', 'Data Structures Mastery (Part 2): Linked Lists, Stacks, Queues & Monotonic Deques', 'Moving pointers with slow and fast runners, an O(1) LRU Cache built from a HashMap and a Doubly Linked List, and monotonic stacks and queues for next-greater problems.', 'data-structures', '["linked-list","stack","queue","lru-cache","leetcode"]', NULL, 'published', '2026-12-03T01:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Data Structures Mastery', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** If you have a pointer to a node, a linked list lets you splice it in or remove it in $O(1)$. Stacks (LIFO) power parsing and monotonic span queries. Deques give you $O(1)$ sliding-window min and max.

## How Pointer & LIFO/FIFO Structures Work

- **Singly / Doubly Linked List**: Nodes can live anywhere on the heap. References connect them. Add a **dummy head and tail** node. This removes the null edge cases when you insert or delete. Use **Floyd''s Tortoise & Hare** (a slow pointer and a fast pointer) to detect cycles and find the midpoint in $O(1)$ space.
- **Monotonic Stack / Deque**: You keep the elements in strictly increasing or strictly decreasing order. Before you push a new element, you pop the elements it dominates. Each element goes in once and comes out at most once. So the total time stays **$O(n)$**.

```mermaid
flowchart LR
    Map["HashMap (Key -> Node ref)"] -->|O1 Lookup| Node["Doubly Linked Node"]
    Head["Dummy Head (Most Recent)"] <--> Node
    Node <--> Tail["Dummy Tail (Least Recent Evict)"]
```

## Complexity & Java Standard Library Choice

| Structure | Key Operations | Java Class | Why Prefer It |
| :--- | :--- | :--- | :--- |
| **Stack (LIFO)** | `push`, `pop`, `peek` in $O(1)$ | `ArrayDeque<T>` | Never use the old synchronized `java.util.Stack` |
| **Queue (FIFO)** | `offer`, `poll`, `peek` in $O(1)$ | `ArrayDeque<T>` | A contiguous circular buffer with low GC overhead |
| **Doubly Linked List** | $O(1)$ splice or unlink when you hold a ref | Custom `Node` / `LinkedHashMap` | You need it for an `O(1)` **LRU Cache** |

## Practical Java Pattern: Monotonic Decreasing Stack

Here''s a classic, *Daily Temperatures*. For each day, find how many days you wait until a warmer temperature. We do it in $O(n)$ time:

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

- **Pitfall:** When you reverse a linked list, save `next = curr.next` first. If you change the `next` pointer before that, you lose the rest of the list.
- **LeetCode / NeetCode Classics:** *Reverse Linked List*, *Linked List Cycle*, *LRU Cache*, *Valid Parentheses*, *Daily Temperatures*, *Sliding Window Maximum*.

## Recommended Sources

- [GeeksforGeeks — Linked List, Stack & Queue](https://www.geeksforgeeks.org/data-structures/)
- [LeetCode — Stack & Linked List Patterns](https://leetcode.com/tag/monotonic-stack/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ds-part-3-trees-bst-heaps-tries', 'Data Structures Mastery (Part 3): Trees, BSTs, Heaps & Tries', 'A guide to hierarchical data: DFS and BFS tree traversals, BST rules, Top-K selection with Min and Max Heaps, and prefix matching with Tries.', 'data-structures', '["trees","heap","trie","priority-queue","leetcode"]', NULL, 'published', '2026-12-03T01:20:00.000Z', '2026-12-04T13:30:00.000Z', 3, '["Diagram","Code"]', 0, 'Data Structures Mastery', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Trees model recursion in a clean way. Heaps find the min, the max, or the Top-K items in $O(n \log k)$. Tries match string prefixes in $O(L)$, no matter how big the dictionary is.

## Choosing the Right Hierarchical Structure

1. **Binary Tree & BST**: In a BST, keys in the left subtree $<$ node $<$ keys in the right subtree. So an **in-order traversal** gives you the keys in sorted order. But an unbalanced BST can skew into a line, and then it becomes $O(n)$. Balanced versions (**AVL**, **Red-Black Trees** like Java `TreeMap`) keep the height at $O(\log n)$.
2. **Binary Heap (`PriorityQueue`)**: A complete binary tree stored inside an array (`parent = (i-1)/2`, `left = 2i+1`). It gives you an $O(1)$ peek at the min or max, and $O(\log n)$ insert and extract. If you only need the top $k$, never sort everything.
3. **Trie (Prefix Tree)**: Each edge is one character. Words with the same prefix share the same path. This gives you $O(\text{word length})$ autocomplete and IP routing.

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
| **Trie** | $O(L)$, L is the word length | $O(L)$ | $O(L)$ | Autocomplete, word search, spellcheck |

## Practical Java Pattern: Top-K Frequent Elements with Min-Heap

The idea is simple. Keep a Min-Heap of size $k$. When it grows past $k$, drop the smallest. The total runtime stays $O(n \log k)$ instead of $O(n \log n)$:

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

- **Pitfall:** When you build a Java `PriorityQueue`, always pass an explicit `Comparator`. Also avoid `a - b`, because it can overflow for integers. Use `Integer.compare(a, b)` instead.
- **LeetCode / NeetCode Classics:** *Invert Binary Tree*, *Validate BST*, *Lowest Common Ancestor*, *Kth Largest Element*, *Find Median from Data Stream*, *Implement Trie*.

## Recommended Sources

- [GeeksforGeeks — Binary Tree, Heap & Trie](https://www.geeksforgeeks.org/binary-tree-data-structure/)
- [LeetCode — Tree & Heap Patterns](https://leetcode.com/tag/heap-priority-queue/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('ds-part-4-graphs-dsu-segment-trees-bloom-filters', 'Data Structures Mastery (Part 4): Graphs, DSU, Segment Trees & Bloom Filters', 'How to store graphs, Union-Find (DSU) with path compression, Segment Trees for range queries on changing data, and Bloom Filters for probabilistic membership checks.', 'data-structures', '["graphs","union-find","segment-tree","bloom-filter","leetcode"]', NULL, 'published', '2026-12-03T01:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Data Structures Mastery', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Use Adjacency Lists for sparse graphs. Use DSU for near-$O(1)$ dynamic connectivity. Use Segment Trees for range updates and queries on data that changes. Use Bloom Filters to skip expensive disk or DB lookups.

## Advanced Structures Every Senior Engineer Knows

1. **Graph Representations**: An **Adjacency List** (`List<List<int[]>>`) takes $O(V + E)$ space. It wins for sparse graphs, which is most real-world graphs. An **Adjacency Matrix** takes $O(V^2)$ space. Use it for dense graphs, or when you need $O(1)$ checks for whether an edge exists.
2. **Disjoint Set Union (Union-Find)**: It tracks connected components while you keep merging edges. Combine **Path Compression** with **Union by Rank/Size**. Then each operation is $O(\alpha(n)) \approx O(1)$ amortized.
3. **Segment Tree / Fenwick Tree (BIT)**: Your array keeps changing, and you still need fast answers. These trees answer range sum, min, or max queries in **$O(\log n)$**. They also handle point and range updates in **$O(\log n)$**.
4. **Bloom Filter**: A bit array plus $k$ hash functions. It tests membership in $O(k)$ time and uses very little RAM. It has **zero false negatives**: if a bit is 0, the key is surely not there. You can tune the false-positive rate. You see it in RocksDB SSTables, CDNs, and duplicate URL filters.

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

- **Pitfall:** An Adjacency Matrix for $10^5$ nodes needs $10^{10}$ cells. Your program crashes with `OutOfMemoryError`.
- **LeetCode / NeetCode Classics:** *Redundant Connection*, *Number of Connected Components*, *Accounts Merge*, *Range Sum Query - Mutable* (Segment or Fenwick Tree).

## Recommended Sources

- [GeeksforGeeks — Disjoint Set & Segment Tree](https://www.geeksforgeeks.org/disjoint-set-data-structures/)
- [CP-Algorithms — Segment Tree & DSU](https://cp-algorithms.com/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('engineering-ai-discover', 'Engineering AI Discover', 'The challenges and choices behind the intelligence layer of AI Discover, Netflix''s new way to find something to watch.', 'ai', '["radar","ai-agent","artificial-intelligence","harness-engineering","recommendation-system","llm"]', NULL, 'published', '2026-12-04T08:39:41.091Z', '2026-12-04T08:39:41.091Z', 2, '[]', 0, NULL, NULL, 'en', NULL, 'https://netflixtechblog.com/engineering-ai-discover-e244944cdc38?source=rss----2615bd06b42e---4', 'Netflix TechBlog', 1, '> [!NOTE]
> **Source:** [Netflix TechBlog](https://netflixtechblog.com/engineering-ai-discover-e244944cdc38?source=rss----2615bd06b42e---4) · **Topic:** `AI` · **Published:** Nov 18, 2026 · **Author:** Netflix Technology Blog

## Overview

The challenges and decisions behind AI Discover’s intelligence layer.

 By Varun Khaitan , Peng Ren , Gary Tang , Itay Teller , Atif Faheem , Nipun Kumar , Donnie DeBoer , Eduardo Lundgren , Matteo Rinaldi , Raghav Bakshi

 Netflix recently launched AI Discover. It is a new tab in their TV app. A small group of members can use it to try new ways to find something to watch. For years, Netflix recommendations worked in the background. They guessed what a member might enjoy from their viewing history. AI Discover moves away from that silent ranking. Instead, members can steer the discovery themselves. A member picks a theme, say “Quick Watches.” They get a row of matching titles. They also get a short note on why each one fits, and a few narrower themes to try next. From there, they can keep narrowing, go somewhere new, or tune what they see.

 Building AI Discover raised a question many teams will know well: how do you deliver a better member experience...? The excerpt stops here, so read the full article for the answer.

## Key Metadata

- **Focus Area:** AI
- **Detected Tags:** `ai-agent`, `artificial-intelligence`, `harness-engineering`, `recommendation-system`, `llm`
- **Origin Link:** [Read full article on Netflix TechBlog](https://netflixtechblog.com/engineering-ai-discover-e244944cdc38?source=rss----2615bd06b42e---4)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('fragments-november-20', 'Fragments: November 20', 'Marcus Borg ran an experiment to see if healthy code is cheaper for agents to review. Between a typical unhealthy pull request and a typical healthy one, the gap adds up to 22 to 35%.', 'ai', '["radar"]', NULL, 'published', '2026-12-04T08:37:55.751Z', '2026-12-04T08:37:55.751Z', 2, '[]', 0, NULL, NULL, 'en', NULL, 'https://martinfowler.com/fragments/2026-11-20.html', 'Martin Fowler', 1, '> [!NOTE]
> **Source:** [Martin Fowler](https://martinfowler.com/fragments/2026-11-20.html) · **Topic:** `AI` · **Published:** Nov 21, 2026 · **Author:** Martin Fowler
 martin@martinfowler.com
 https://martinfowler.com

## Overview

Marcus Borg describes an experiment. He wanted to find out if healthy code is cheaper for agents to review.

 Compare a typical unhealthy pull request (CodeHealth 2.8) with a typical healthy one (9.7). The gap between them adds up to 22 to 35%.

 The health scores come from CodeScene. The experiment used three LLMs and 465 pull requests from 246 open source repositories. Each pull request went through a review-and-fix pipeline with five agents. The team also looked at which code smells raised the costs. Out of the smells CodeScene finds, they pointed to two: Complex Method and Complex Conditional.

 So here is one more drop of evidence: good quality code matters in agentic engineering.

  ❄                ❄                ❄                ❄                ❄

 Gergely Orosz:

 One use for AI: those 100-page terms-of-service agreements you MUST accept, for example to play a game or to sign up for a... (the excerpt stops here; read the full post for the rest).

## Key Metadata

- **Focus Area:** AI
- **Detected Tags:** `AI`
- **Origin Link:** [Read full article on Martin Fowler](https://martinfowler.com/fragments/2026-11-20.html)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('frontend-part-1-browser-rendering-dom-event-loop', 'Modern Frontend Engineering (Part 1): Browser Rendering Pipeline & JS Event Loop', 'How browsers turn HTML, CSS, and JavaScript into 60fps frames (DOM, CSSOM, Layout, Paint, Compositing), and how the Event Loop schedules microtasks and macrotasks.', 'frontend', '["browser-internals","event-loop","dom","web-performance"]', NULL, 'published', '2026-12-03T03:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Modern Frontend Engineering', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Every visual update goes through `DOM + CSSOM -> Render Tree -> Layout -> Paint -> Composite`. Want smooth frames? Animate only properties the GPU can composite (`transform`, `opacity`). And keep each JS task under 50ms.

## The Critical Rendering Path

1. **DOM & CSSOM**: The browser parses HTML into the DOM piece by piece. But a `<link rel="stylesheet">` is **render-blocking**. Nothing renders until the CSSOM is complete. A `<script>` tag without `defer` or `async` pauses HTML parsing.
2. **Render Tree**: The browser combines the visible DOM nodes with their computed styles. It skips anything with `display: none`.
3. **Layout (Reflow)**: The browser computes the exact `(x, y, width, height)` box for each element.
4. **Paint & Composite**: The browser rasterizes the layers and hands them to the GPU compositor. If you animate `top` or `left`, the browser must redo **Layout + Paint** on every frame. That is expensive. If you animate `transform` and `opacity`, the work runs only on the **compositor thread**.

```mermaid
flowchart LR
    HTML["HTML -> DOM"] --> Tree["Render Tree"]
    CSS["CSS -> CSSOM"] --> Tree
    Tree --> Layout["Layout (Geometry)"]
    Layout --> Paint["Paint (Pixels / Layers)"]
    Paint --> Comp["GPU Composite"]
```

## JavaScript Event Loop: Microtasks vs Macrotasks

JavaScript runs synchronously on a single Call Stack. When the stack is empty, the Event Loop runs **all** queued **Microtasks** (`Promise.then`, `queueMicrotask`, `MutationObserver`). Only after that does it run the next **Macrotask** (`setTimeout`, click handlers, I/O callbacks) or render a browser frame (`requestAnimationFrame`). Here''s a quick test:

```typescript
console.log("1: sync start");
setTimeout(() => console.log("4: macrotask (setTimeout)"), 0);
Promise.resolve().then(() => console.log("3: microtask (Promise)"));
console.log("2: sync end");
// Output order: 1 -> 2 -> 3 -> 4
```

## Key Pitfalls & Takeaways

- **Layout Thrashing**: Say you change `el.style.width` and then read `el.offsetHeight` right away, inside a loop. Each read forces a synchronous reflow. Batch your DOM reads first, then do your writes.
- **Long Tasks (> 50ms)**: Heavy synchronous JS blocks painting and input handling. Break big work into pieces with `requestAnimationFrame` or `scheduler.yield()`.

## Recommended Sources

- [Google web.dev — Critical Rendering Path](https://web.dev/articles/critical-rendering-path/render-tree-construction)
- [MDN Web Docs — Event Loop & Concurrency](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Event_loop)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('frontend-part-2-react-nextjs-fiber-ssr-rsc', 'Modern Frontend Engineering (Part 2): React Fiber, Hydration, SSR & Server Components', 'How React Fiber reconciles UI trees, why hydration mismatches happen, and how the Next.js App Router mixes Streaming SSR with React Server Components.', 'frontend', '["react","nextjs","rsc","ssr","hydration"]', NULL, 'published', '2026-12-03T03:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Modern Frontend Engineering', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** React Fiber schedules UI reconciliation in a way that can be interrupted. Streaming SSR sends HTML right away, before the JS loads. React Server Components (RSC) keep non-interactive data-fetching code out of the client bundle completely.

## Rendering Architectures Compared

| Strategy | Where HTML Builds | JS Sent to Browser | Best For |
| :--- | :--- | :--- | :--- |
| **CSR (SPA)** | In the client browser, after JS loads | The whole app plus deps | Heavy tools or canvases behind a login |
| **SSR + Hydration** | On the server, per request | The interactive component tree | Dynamic SEO pages, personalized feeds |
| **SSG / ISR** | At build time, or by revalidating in the background | The interactive component tree | Blogs, docs, marketing landing pages |
| **RSC + Streaming (Next.js App Router)** | Server Components on the server; `''use client''` on the client | Only the `''use client''` islands | Mixes of content and app (cuts bundle size a lot) |

```mermaid
flowchart LR
    Req["Browser Request"] --> Server["Next.js Server (RSC)"]
    Server -->|"Stream HTML + Suspense Chunks"| Browser["Instant First Paint (LCP)"]
    Server -->|"Zero JS for Server Components"| Bundle["Small Client JS (''use client'' only)"]
    Bundle --> Hydrate["Selective Hydration"]
```

## React Fiber & Hydration Hygiene

- **Fiber & Keys**: React''s Fiber reconciler splits rendering into small units of work. It diffs lists by `key`. If you use array indices as `key` on a list that gets reordered, state can get mixed up in subtle ways. Always use stable IDs from your data.
- **Hydration Mismatch**: This happens when the HTML from the server is different from the first client render. Common causes: reading `window.innerWidth`, `Date.now()`, or `Math.random()` directly during render. Another one is nesting a `<div>` inside a `<p>`. Move browser-only reads into `useEffect`.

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

- Keep your `''use client''` boundaries as small as you can. Put them close to the interactive leaves of the tree.
- Wrap slow async data in `<Suspense fallback={<Skeleton />}>`. Then the fast UI above the fold streams to the user right away.

## Recommended Sources

- [React Official Docs — Server Components & Rendering](https://react.dev/reference/rsc/server-components)
- [Next.js Docs — Rendering & Composition Patterns](https://nextjs.org/docs/app/building-your-application/rendering)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('frontend-part-3-state-management-caching-data-fetching', 'Modern Frontend Engineering (Part 3): State Management, Caching & Data Fetching', 'Keep client UI state apart from server cache state, use TanStack Query stale-while-revalidate, avoid Context re-render storms, and do optimistic updates.', 'frontend', '["state-management","react-query","caching","react"]', NULL, 'published', '2026-12-03T03:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Modern Frontend Engineering', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Most frontend state is really a **remote server cache**, not local UI state. So don''t hand-write `useEffect` plus Redux boilerplate. Let a cache library built for this (TanStack Query or SWR) handle deduplication, retries, and stale-while-revalidate.

## Four Distinct Types of Frontend State

1. **URL State**: Search filters, pagination, the active tab. This belongs in URL query params (`useSearchParams`). Then links can be shared, and the state survives a refresh.
2. **Local UI State**: Is a modal open or closed? What is in a controlled input? Keep this close to the component with `useState` or `useReducer`.
3. **Global Client State**: Theme preference, or a multi-step wizard. Use a small store with selectors (`Zustand`). Avoid one big Context provider. A Context re-renders every consumer whenever any field changes.
4. **Server Cache State**: Data that the backend API owns. It needs caching, background refresh, request deduplication, and invalidation.

```mermaid
flowchart LR
    Comp["UI Component"] --> Cache{"TanStack Query Cache"}
    Cache -- "Fresh" --> Instant["Return Immediately"]
    Cache -- "Stale" --> StaleUI["Render Stale Data + Background Refetch"]
    StaleUI --> API["GET /api/posts"]
    API -->|Update Cache| Comp
```

## Practical Pattern: Optimistic Updates with Rollback

With an optimistic update, you change the UI first and call the server second. If the call fails, you roll back to the saved snapshot:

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

- **Pitfall:** You fetch data in `useEffect` without an `AbortController`. The user clicks fast, and the responses come back out of order. Now you have a race condition.
- **Pitfall:** Storing derived values (`filteredItems`) in `useState` leads to sync bugs. Compute derived state inline. Use `useMemo` only when the work is really expensive.

## Recommended Sources

- [React Official Docs — Managing State](https://react.dev/learn/managing-state)
- [TanStack Query Documentation](https://tanstack.com/query/latest/docs/framework/react/overview)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('frontend-part-4-core-web-vitals-bundling-security', 'Modern Frontend Engineering (Part 4): Core Web Vitals, Bundling & Web Security', 'How to hit Google''s Core Web Vitals (LCP < 2.5s, INP < 200ms, CLS < 0.1), tree-shake your bundles, and defend against XSS, CSRF, and broken CSP headers.', 'frontend', '["core-web-vitals","web-performance","web-security","xss","csrf"]', NULL, 'published', '2026-12-03T03:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Modern Frontend Engineering', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Measure **LCP**, **INP**, and **CLS** (Google''s Core Web Vitals) for real users. Load heavy libraries lazily, in separate chunks. Use `HttpOnly` cookies, a strict Content Security Policy (CSP), and never put unsanitized data into `innerHTML`.

## Core Web Vitals (Google `web.dev` Benchmarks)

| Metric | Measures | Good Target (p75) | Top Fix |
| :--- | :--- | :--- | :--- |
| **LCP** (Largest Contentful Paint) | How long the main hero content takes to load | `< 2.5s` | SSR/RSC HTML, `fetchPriority="high"` on the hero image, AVIF/WebP, low TTFB |
| **INP** (Interaction to Next Paint) | How fast the page responds to input, over the whole session | `< 200ms` | Ship less client JS, break up tasks over 50ms, debounce heavy filters |
| **CLS** (Cumulative Layout Shift) | Unexpected jumps in the layout | `< 0.1` | Always reserve `width`/`height` or `aspect-ratio`, preload self-hosted fonts |

```mermaid
flowchart LR
    CWV["Core Web Vitals"] --> LCP["LCP < 2.5s (Preload Hero + SSR)"]
    CWV --> INP["INP < 200ms (No Long JS Tasks)"]
    CWV --> CLS["CLS < 0.1 (Fixed Image & Font Boxes)"]
```

## Bundling & Code Splitting

Use ES Modules (`import { x } from ''lib''`). Then bundlers (**Turbopack / Vite / Rollup**) can **tree-shake**, which means they drop exports you never use. Also lazy-load heavy panels that users may never open (`const DiagramModal = dynamic(() => import(''./MermaidModal''))`). This keeps the first page load tiny.

## Frontend Security Checklist

1. **XSS (Cross-Site Scripting)**: React escapes JSX text for you. The exception is when you pass untrusted input into `dangerouslySetInnerHTML` or `javascript:` URLs. Clean any raw HTML with DOMPurify. And send a strict **Content Security Policy (CSP)** header.
2. **CSRF (Cross-Site Request Forgery)**: If you authenticate with cookies, mark session cookies `HttpOnly; Secure; SameSite=Lax` (or `Strict`). Also check CSRF tokens on every request that changes state.
3. **Never Store Secrets in Client Bundles**: `NEXT_PUBLIC_*` variables ship as plain text inside your JavaScript. Anyone can read them. Keep API keys on the server only.

## Recommended Sources

- [Google web.dev — Core Web Vitals](https://web.dev/explore/learn-core-web-vitals)
- [OWASP — Cross-Site Scripting (XSS) Prevention](https://cheatsheetseries.owasp.org/cheatsheets/Cross_Site_Scripting_Prevention_Cheat_Sheet.html)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('how-bee-implemented-zero-operator-access-for-personal-ai-on-aws', 'How Bee implemented Zero Operator Access for personal AI on AWS', 'Bee, an Amazon company, built a personal AI wearable where no operator can get to customer data. Not Bee engineers, not other Amazon employees, and not AWS infrastructure operators.', 'infra', '["radar","customer solutions"]', NULL, 'published', '2026-12-04T08:37:55.747Z', '2026-12-04T08:37:55.747Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://aws.amazon.com/blogs/architecture/how-bee-implemented-zero-operator-access-for-personal-ai-on-aws/', 'AWS Architecture Blog', 1, '> [!NOTE]
> **Source:** [AWS Architecture Blog](https://aws.amazon.com/blogs/architecture/how-bee-implemented-zero-operator-access-for-personal-ai-on-aws/) · **Topic:** `Infra` · **Published:** Nov 21, 2026 · **Author:** Gopinath Jagadesan

## Overview

Bee is an Amazon company. It built a personal AI wearable. Here''s the key part: there is no way for operators to access customer data. That covers Bee engineers, other Amazon employees, and AWS infrastructure operators. The article shows how Bee uses Amazon EC2 instance attestation and the AWS Nitro System to reach Zero Operator Access (ZOA).

## Key Metadata

- **Focus Area:** Infra
- **Detected Tags:** `customer solutions`
- **Origin Link:** [Read full article on AWS Architecture Blog](https://aws.amazon.com/blogs/architecture/how-bee-implemented-zero-operator-access-for-personal-ai-on-aws/)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('how-netflix-turns-low-fidelity-media-into-production-grade-hdr-with-glownet', 'How Netflix Turns Low-Fidelity Media into Production-Grade HDR with GlowNet', 'GlowNet is a Netflix model that turns compressed, low-fidelity SDR media into high-fidelity, scene-referred images ready for HDR production work.', 'infra', '["radar","generative-ai","image-processing","machine-learning","computer-vision","media"]', NULL, 'published', '2026-12-04T08:37:55.745Z', '2026-12-04T08:37:55.745Z', 2, '[]', 0, NULL, NULL, 'en', NULL, 'https://netflixtechblog.com/how-netflix-turns-low-fidelity-media-into-production-grade-hdr-with-glownet-a13b8b1ae8da?source=rss----2615bd06b42e---4', 'Netflix TechBlog', 1, '> [!NOTE]
> **Source:** [Netflix TechBlog](https://netflixtechblog.com/how-netflix-turns-low-fidelity-media-into-production-grade-hdr-with-glownet-a13b8b1ae8da?source=rss----2615bd06b42e---4) · **Topic:** `Infra` · **Published:** Dec 1, 2026 · **Author:** Netflix Technology Blog

## Overview

Leo Isikdogan , Adam Davis, Francesco Luigi Giardiello, Benjamin Babcock, Carolyn Soo, Ananya Poddar, Nagendra Kamath, Patrick Hulce, Dao Mi, Pablo Delgado, Joseph McCormick, Paul Debevec

 People often judge image quality by one number: resolution. But in professional media production, more pixels are only a small part of the story. Resolution is just one way to improve an image. Each pixel also needs enough bit depth, dynamic range, and color information. Without that, it cannot survive compositing, color grading, and HDR finishing.

 GlowNet is an image and video enhancement model. Netflix uses it to meet these real production needs. It takes SDR media that is compressed, low-fidelity, and display-referred. Then it rebuilds an uncompressed, high-fidelity, scene-referred version. All of this happens in a single workflow. It cleans up compression artifacts. It raises bit depth from 8-bit to 16-bit. It expands the dynamic range and the color gamut. And it upscales... (the excerpt stops here; read the full article for the rest).

## Key Metadata

- **Focus Area:** Infra
- **Detected Tags:** `generative-ai`, `image-processing`, `machine-learning`, `computer-vision`, `media`
- **Origin Link:** [Read full article on Netflix TechBlog](https://netflixtechblog.com/how-netflix-turns-low-fidelity-media-into-production-grade-hdr-with-glownet-a13b8b1ae8da?source=rss----2615bd06b42e---4)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('i-killed-a-sqlite-writer-mid-commit-to-see-what-would-survive', 'I killed a SQLite writer mid-commit to see what would survive', 'Alex Georgiev killed and corrupted a WAL-mode SQLite database on purpose. An uncommitted transaction vanished cleanly. But cutting 200 bytes off a WAL file lost a whole 50-row commit.', 'database', '["radar","sqlite","database","performance","devops"]', NULL, 'published', '2026-12-04T08:37:57.092Z', '2026-12-04T08:37:57.092Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://dev.to/alexgeorgiev17/i-killed-a-sqlite-writer-mid-commit-to-see-what-would-survive-b38', 'Dev.to · Database', 1, '> [!NOTE]
> **Source:** [Dev.to · Database](https://dev.to/alexgeorgiev17/i-killed-a-sqlite-writer-mid-commit-to-see-what-would-survive-b38) · **Topic:** `Database` · **Published:** Nov 28, 2026 · **Author:** Alex Georgiev

## Overview

Alex Georgiev broke a WAL-mode SQLite database on purpose. He killed the writer and corrupted the files to see what would survive. First, an uncommitted transaction vanished cleanly. The second result was a surprise. He chopped 200 bytes off a WAL file that was otherwise fine. SQLite did not drop just the damaged part. It threw away a whole 50-row commit.

## Key Metadata

- **Focus Area:** Database
- **Detected Tags:** `sqlite`, `database`, `performance`, `devops`
- **Origin Link:** [Read full article on Dev.to · Database](https://dev.to/alexgeorgiev17/i-killed-a-sqlite-writer-mid-commit-to-see-what-would-survive-b38)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('infra-part-1-kubernetes-architecture-control-plane-pods', 'Cloud & Kubernetes Infrastructure (Part 1): K8s Architecture, Control Plane & Pods', 'How Kubernetes keeps the cluster matching your desired state, through the API Server, etcd, Scheduler, Controller Manager, Kubelet, and the Pod lifecycle.', 'infra', '["kubernetes","infrastructure","etcd","pods"]', NULL, 'published', '2026-12-03T05:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Cloud & Kubernetes Infrastructure', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Kubernetes is a **declarative reconciliation loop**. You send your desired state as YAML to the **API Server**. It saves that state in **etcd**. Then controllers and the **Kubelet** keep pushing the worker nodes until they match it.

## Control Plane vs Worker Nodes

- **API Server (`kube-apiserver`)**: The only gate for all `kubectl` and internal reads and writes. It handles auth, admission control, and schema validation.
- **etcd**: A distributed key-value store that uses Raft. It holds the whole desired state of the cluster.
- **Scheduler (`kube-scheduler`)**: Puts each new, unassigned Pod on a suitable worker node. It looks at CPU and RAM requests, node affinity, and taints and tolerations.
- **Controller Manager**: Runs the reconciliation loops (`Deployment` -> `ReplicaSet` -> `Pod` counts).
- **Worker Node (`kubelet` + `containerd` + `kube-proxy`)**: The `kubelet` runs Pods through the CRI (`containerd`). It reports Pod status back to the API Server.

```mermaid
flowchart LR
    Kubectl["kubectl apply"] --> API["API Server"]
    API <--> Etcd[("etcd Raft Store")]
    API <--> Sched["Scheduler"]
    API <--> Ctrl["Controller Manager"]
    API <--> Kubelet["Worker Node: Kubelet + containerd"]
```

## Pod Lifecycle Essentials

A **Pod** is the smallest unit that Kubernetes schedules. It wraps one or more tightly coupled containers. They share one network IP (so they talk over `localhost`) and the same mounted volumes. Treat Pods as **ephemeral** (short-lived). Rely on a `Deployment` for stateless apps. Use a `StatefulSet` when you need ordered identities and stable PVCs, like for Kafka or databases.

## Key Takeaways

- In production, never edit live cluster objects by hand. Commit your manifests to Git instead.
- Split workloads into dedicated node pools with **taints and tolerations**. For example, keep GPU/ML pods or StatefulSets away from bursty stateless APIs.

## Recommended Sources

- [Kubernetes Official Docs — Cluster Architecture](https://kubernetes.io/docs/concepts/architecture/)
- [Kubernetes Official Docs — Pod Lifecycle](https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('infra-part-2-kubernetes-scaling-probes-ha', 'Cloud & Kubernetes Infrastructure (Part 2): Probes, Resource Limits, PDBs & Autoscaling', 'How to make Kubernetes workloads ready for production traffic with Startup, Readiness, and Liveness probes, CPU and memory requests vs limits, PDBs, and HPA.', 'infra', '["kubernetes","autoscaling","reliability","probes"]', NULL, 'published', '2026-12-03T05:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Cloud & Kubernetes Infrastructure', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Set your `readinessProbe` and `livenessProbe` correctly. Know the difference between `requests` (the floor used for scheduling) and `limits` (the ceiling for OOM and CPU). Add **PodDisruptionBudgets (PDB)** so a node upgrade never takes down all your replicas.

## Probes: Stop Killing Healthy Slow-Starting Pods

| Probe Type | Action on Failure | What It Should Check |
| :--- | :--- | :--- |
| **`startupProbe`** | Kills the container if startup takes longer than the threshold | Protects slow-booting Spring Boot apps before the liveness probe starts |
| **`readinessProbe`** | Removes the Pod IP from the Service `EndpointSlice`, so it gets no traffic | The app is ready and key local warmups are done (don''t fail because a flaky external API is down) |
| **`livenessProbe`** | Restarts the container (watch out for `CrashLoopBackOff`) | Only a deadlock or a broken process. Never check external DB health here |

```mermaid
flowchart LR
    Start["Container Start"] --> Startup{"startupProbe OK?"}
    Startup -- Yes --> Ready{"readinessProbe OK?"}
    Ready -- Yes --> Traffic["Receive Service Traffic"]
    Ready -- No --> Remove["Remove from Service Endpoints"]
    Startup -- Live Check Fails --> Restart["Kubelet Restarts Pod"]
```

## Production Deployment Spec Snippet

Note that the memory request equals the memory limit:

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

- **HPA (HorizontalPodAutoscaler)** changes the number of replicas based on CPU, memory, or custom Prometheus metrics. **KEDA** adds event-driven scaling, for example on Kafka consumer lag or RabbitMQ queue depth.
- **PDB (`minAvailable: 2` or `maxUnavailable: 1`)** makes sure a node drain never evicts all healthy replicas at the same time.

## Recommended Sources

- [Kubernetes Docs — Configure Liveness, Readiness & Startup Probes](https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/)
- [Kubernetes Docs — Pod Disruption Budgets](https://kubernetes.io/docs/concepts/workloads/pods/disruptions/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('infra-part-3-terraform-iac-state-modules-drift', 'Cloud & Kubernetes Infrastructure (Part 3): Terraform IaC, State Locking, Modules & Drift', 'How to manage cloud infrastructure safely as versioned code, with Terraform DAG planning, encrypted remote state locking, reusable modules, and drift checks.', 'infra', '["terraform","iac","cloud","devops"]', NULL, 'published', '2026-12-03T05:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Cloud & Kubernetes Infrastructure', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** **Terraform** turns cloud infrastructure into pull requests that people can review. Always store `.tfstate` remotely, with encryption and locking. Split your state by blast radius. And review `terraform plan` before every apply.

## Declarative Dependency Graph & Remote State

Terraform compares three things: your `.tf` HCL files, the recorded **state file**, and the live cloud APIs. From that, it builds an execution plan as a Directed Acyclic Graph (DAG). This is what `terraform plan` shows you.

```mermaid
flowchart LR
    HCL["Terraform Modules (.tf)"] --> Plan["terraform plan (Diff vs State + Cloud)"]
    Plan --> PR["PR Review & Approval"]
    PR --> Apply["terraform apply (Acquire Remote State Lock)"]
    Apply --> Cloud["Provision VPC / EKS / RDS"]
    Apply --> State[("Encrypted S3 / GCS State + Lock")]
```

## Production State & Module Rules

1. **Never commit `terraform.tfstate` to Git**: State holds resource IDs, and sometimes sensitive attributes too. Store it in S3 (with `use_lockfile = true` or a DynamoDB lock), GCS, or Terraform Cloud. Turn on versioning and KMS encryption.
2. **Isolate Blast Radius**: Put networking (`vpc/`), stateful databases (`rds/`), and Kubernetes clusters (`eks/`) in separate state workspaces. Then a routine cluster change can never put a database at risk of being destroyed.
3. **Reusable Versioned Modules**: Pin module versions (`?ref=v1.4.0`) and provider constraints (`required_version`, `~> 5.0`). This way, builds give the same result months later.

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

When someone edits things by hand in the AWS or GCP console, you get **drift**. The live setup no longer matches your code. Run `terraform plan -detailed-exitcode` as a scheduled CI check. It alerts your team when live infrastructure moves away from what is in Git.

## Recommended Sources

- [HashiCorp Terraform Docs — State & Locking](https://developer.hashicorp.com/terraform/language/state)
- [Google Cloud — Best Practices for Using Terraform](https://cloud.google.com/docs/terraform/best-practices-for-terraform)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('infra-part-4-cloud-security-vpc-iam-secrets-dr', 'Cloud & Kubernetes Infrastructure (Part 4): Cloud Security, VPCs, IAM, Secrets & DR', 'Layered defense for cloud infrastructure: public and private VPC subnets, least-privilege IAM, secret rotation with Vault or KMS, and RPO/RTO planning.', 'infra', '["cloud-security","vpc","iam","disaster-recovery"]', NULL, 'published', '2026-12-03T05:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Cloud & Kubernetes Infrastructure', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Put databases and compute pods inside **private subnets**. Get rid of static, long-lived API keys by giving workloads their own IAM identity (IRSA / Workload Identity). And test your backups against concrete **RPO** and **RTO** targets.

## Network Segmentation & Least-Privilege Identity

- **VPC Subnet Tiering**: Only edge load balancers and NAT Gateways live in **public subnets**. Your app''s Kubernetes nodes live in **private subnets**. Managed databases live in **isolated subnets**, with no direct traffic in from the internet.
- **Workload Identity over Static Keys**: On EKS or GKE, bind Kubernetes `ServiceAccount` tokens directly to scoped cloud IAM roles (AWS IRSA / GCP Workload Identity Federation). Don''t store `AWS_SECRET_ACCESS_KEY` inside `.env` files.
- **Secrets Management**: Store credentials in AWS Secrets Manager, GCP Secret Manager, or HashiCorp Vault. Sync them into pods with the External Secrets Operator or CSI drivers. Never commit secrets to Git.

```mermaid
flowchart LR
    Internet["Internet"] --> Pub["Public Subnet: ALB / NAT Gateway"]
    Pub --> Priv["Private Subnet: App Pods (IAM Role)"]
    Priv --> Iso["Isolated Subnet: PostgreSQL / Redis (KMS Encrypted)"]
```

## Disaster Recovery: RPO vs RTO

| Metric | Question Answered | Typical Pattern |
| :--- | :--- | :--- |
| **RPO (Recovery Point Objective)** | How much recent data can we afford to lose? | Sync Multi-AZ replication (`RPO ~ 0`), or cross-region async WAL plus snapshots (`RPO < 5m`) |
| **RTO (Recovery Time Objective)** | How fast must the service come back after a region fails? | Active-Passive warm standby, or Active-Active multi-region DNS failover |

## Key Pitfalls & Takeaways

- **A backup you never tested is not a backup**: Automate regular restore drills into an isolated staging VPC. This checks your real RTO and confirms the schema is intact.

## Recommended Sources

- [AWS Well-Architected — Security Pillar](https://docs.aws.amazon.com/wellarchitected/latest/security-pillar/welcome.html)
- [Google Cloud Architecture Framework — Reliability & DR](https://cloud.google.com/architecture/framework/reliability)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('introducing-spring-ai-agent-type-safe-agentic-foundations-for-java-and-kotlin', 'Introducing Spring AI Agent: Type-Safe Agentic Foundations for Java and Kotlin', 'The Spring AI team introduces Spring AI Agent, a new project that brings type-safe agentic foundations to Java and Kotlin.', 'java', '["radar"]', NULL, 'published', '2026-12-04T08:39:41.095Z', '2026-12-04T08:39:41.095Z', 2, '[]', 0, NULL, NULL, 'en', NULL, 'https://spring.io/blog/2026/12/03/spring-ai-agent-announcement', 'Spring Engineering Blog', 1, '> [!NOTE]
> **Source:** [Spring Engineering Blog](https://spring.io/blog/2026/12/03/spring-ai-agent-announcement) · **Topic:** `Java` · **Published:** Dec 3, 2026 · **Author:** sdeleuze

## Overview

The Spring AI team has introduced Spring AI Agent. It is a new project that brings type-safe agentic foundations to Java and Kotlin.

 An agent is a model plus a harness. Spring AI already lets you build one with ChatClient . The recent Spring AI 2.1 release added three things: session memory with compaction, tool call confirmation, and reasoning that survives round trips to the model.

 Spring AI Agent is a set of modules built on Spring AI 2.1. It adds:

 foundations designed for any kind of agent,

 a new way to build and orchestrate agents with type-safe graphs,

 enterprise-grade agentic features, such as durability,

 interoperability through A2A protocol support.

 For the next few months, Spring AI Agent is incubating in spring-projects-experimental/spring-ai-agent. The team wants to collect your feedback there. After that, they plan to merge it into Spring AI as part of Spring AI 3.0, to be r... (the excerpt stops here; read the full post for the rest).

## Key Metadata

- **Focus Area:** Java
- **Detected Tags:** `Java`
- **Origin Link:** [Read full article on Spring Engineering Blog](https://spring.io/blog/2026/12/03/spring-ai-agent-announcement)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('java-part-1-collections-generics-records-streams', 'Java & Spring Boot Mastery (Part 1): Collections Internals, Records, Sealed Types & Streams', 'How HashMap treeification, ArrayList growth, and ConcurrentHashMap work inside, plus modern Java 17/21 Records, Sealed classes, and Streams.', 'java', '["java","collections","hashmap","records","streams"]', NULL, 'published', '2026-12-03T08:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Java & Spring Boot Mastery', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Know how Java collections work inside. A `HashMap` bin turns into a red-black tree at 8 entries. `ConcurrentHashMap` uses CAS plus per-bin locks. Model immutable data with `record` plus `sealed interface`. And skip Streams when tight loops or checked exceptions make the code harder to read.

## Collection Internals Every Senior Java Dev Knows

| Class | Backing Structure | Key Growth / Concurrency Mechanism | Pitfall |
| :--- | :--- | :--- | :--- |
| **`ArrayList`** | A contiguous `Object[]` | Grows by `1.5x` (`old + (old >> 1)`) | Pre-size it with `new ArrayList<>(n)` when you know the size |
| **`HashMap`** | A bucket array plus linked lists or trees | Resizes `2x` at a `0.75` load factor; **turns a bin into a Red-Black Tree at >= 8** | If a key changes and breaks `equals`/`hashCode`, you lose that entry |
| **`ConcurrentHashMap`** | CAS plus `synchronized` on each bucket head | Reads need no lock (`volatile`); writes lock only one bin | Never allows `null` keys or values |
| **`ArrayDeque`** | A circular `Object[]` | Doubles its capacity (`2x`) | Faster than `LinkedList` for both stacks and queues |

```mermaid
flowchart LR
    Put["map.put(k, v)"] --> Hash["Hash & Bucket Index"]
    Hash --> Bin{"Bucket Chain Length >= 8?"}
    Bin -- "No" --> List["Append Linked Node O(1) avg"]
    Bin -- "Yes (Table >= 64)" --> Tree["Treeify to Red-Black Tree O(log n) worst"]
```

## Modern Java 17/21 Algebraic Data Types (`record` + `sealed`)

Combine a `sealed interface` with `record` types and a Java 21 pattern-matching `switch`. Now the compiler checks that you handled every case of your domain model:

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
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('java-part-2-jvm-classloading-memory-gc', 'Java & Spring Boot Mastery (Part 2): JVM Classloading, Memory Model & GC Tuning', 'How JVM Classloaders, Heap generations, TLABs, Metaspace, and Escape Analysis work, plus how to choose between G1GC and Generational ZGC.', 'java', '["jvm","garbage-collection","zgc","g1gc","java"]', NULL, 'published', '2026-12-03T08:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Java & Spring Boot Mastery', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** The JVM allocates objects fast, thanks to thread-local TLABs and JIT escape analysis. It splits memory into the Heap (`-Xmx`) and native memory (Metaspace and Stacks). For GC, you pick G1GC (balanced throughput) or Generational ZGC (pauses under a millisecond).

## Classloading & JVM Memory Regions

1. **Classloading**: Three classloaders load bytecode: Bootstrap, then Platform, then Application. They use **parent delegation**, which means each loader asks its parent first. The steps are `load`, then `link`, then `initialize`.
2. **Heap (`-Xmx`)**: This holds your objects. It has a Young Gen (Eden plus Survivor spaces) and an Old Gen. Each thread gets its own **TLAB** (Thread-Local Allocation Buffer). Inside it, the thread allocates by just bumping a pointer, with no locks.
3. **Non-Heap Native Memory**: This includes **Metaspace** (class metadata; watch for leaks from dynamic proxy generation), the JIT Code Cache, Thread Stacks (`~1MB` per platform thread), and Direct `ByteBuffer`s (Netty/NIO).

```mermaid
flowchart LR
    Alloc["new OrderDTO()"] --> Escape{"JIT Escape Analysis?"}
    Escape -- "Does not escape method" --> Stack["Scalar Replacement / Stack Alloc (Zero GC!)"]
    Escape -- "Escapes method" --> TLAB["Fast Bump-Pointer in Thread TLAB (Eden)"]
```

## G1GC vs Generational ZGC (Java 21+)

| Dimension | G1GC (Default) | Generational ZGC (`-XX:+UseZGC -XX:+ZGenerational`) |
| :--- | :--- | :--- |
| **Pause Times** | Usually 50–200ms stop-the-world (STW) evacuation pauses | Under a millisecond (`< 1ms`), with concurrent relocation |
| **Throughput / CPU** | Higher peak throughput, less CPU overhead | A bit more CPU overhead for colored pointers and barriers |
| **Container Flag** | `-XX:MaxRAMPercentage=75.0` | `-XX:MaxRAMPercentage=75.0 -XX:+UseZGC -XX:+ZGenerational` |

> [!TIP]
> Want to go deeper on container sizing and GC logging flags? See the [Java Backend Engineering Handbook](/books/java-backend-handbook).

## Recommended Sources

- [Oracle HotSpot VM Garbage Collection Tuning Guide](https://docs.oracle.com/en/java/javase/21/gctuning/)
- [Baeldung — JVM Memory & Garbage Collectors](https://www.baeldung.com/jvm-garbage-collectors)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('java-part-3-concurrency-jmm-locks-completablefuture-virtual-threads', 'Java & Spring Boot Mastery (Part 3): Concurrency, JMM, CompletableFuture & Virtual Threads', 'A guide to the Java Memory Model (volatile, happens-before), ReentrantLock vs synchronized, CompletableFuture fan-out, and Java 21 Virtual Threads.', 'java', '["java-concurrency","virtual-threads","jmm","completablefuture"]', NULL, 'published', '2026-12-03T08:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Java & Spring Boot Mastery', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Understand `happens-before` visibility. `volatile` does not make `count++` atomic. For I/O concurrency, prefer `CompletableFuture` with timeouts, or Java 21 Virtual Threads. And if a lock wraps I/O, use `ReentrantLock` instead of `synchronized`.

## Java Memory Model (JMM) in 3 Rules

1. **Visibility vs Atomicity**: `volatile` makes sure other threads see the latest value. Its **happens-before** edge stops instruction reordering. But `volatile int count; count++;` is still a race. The `++` is a read, a change, and a write, and it is not atomic. Use `AtomicInteger` or `LongAdder` instead.
2. **Thread Pools**: Always set limits on `ThreadPoolExecutor` queues and thread counts. Under traffic spikes, don''t blindly use unbounded `Executors.newCachedThreadPool()` or `newFixedThreadPool()`.
3. **Virtual Threads (Java 21+)**: Lightweight continuations that live on the heap (`spring.threads.virtual.enabled=true`). Never pool virtual threads. To limit how many calls hit a downstream service, use semaphores (see [Java Virtual Threads Deep Dive](/posts/java-virtual-threads-deep-dive)).

```mermaid
flowchart LR
    Task["Concurrent I/O Work"] --> FanOut["CompletableFuture.allOf(...) + orTimeout"]
    Task --> Loom["Executors.newVirtualThreadPerTaskExecutor()"]
    Loom --> Lock["Guard Blocking I/O with ReentrantLock (Avoid Pinning in JDK 21)"]
```

## Practical Pattern: Bounded Parallel Fan-Out with `CompletableFuture`

Two calls run in parallel, each with a timeout. A failed orders call gives an empty list:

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
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('java-part-4-spring-boot-ioc-aop-jpa-production', 'Java & Spring Boot Mastery (Part 4): IoC, AOP Proxies, JPA N+1 & Production Setup', 'Why Spring AOP proxies break on self-invocation, how to remove Hibernate N+1 queries, and how to set up Flyway migrations and Micrometer monitoring.', 'java', '["spring-boot","spring-data-jpa","hibernate","flyway","java"]', NULL, 'published', '2026-12-03T08:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Java & Spring Boot Mastery', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Spring wraps your beans in **AOP proxies**. Because of this, `@Transactional` and `@Cacheable` silently do nothing when you call `this.method()` on the same bean (self-invocation). Keep `open-in-view: false`. Fetch associations explicitly to stop N+1 queries. And manage your schema with Flyway.

## Spring IoC & Proxy Traps

Spring builds your beans through the `ApplicationContext` and injects their dependencies. Prefer **constructor injection**, because it keeps fields immutable and makes unit tests easy. Finally, Spring wraps annotated beans in **CGLIB / JDK Dynamic Proxies**.

```mermaid
flowchart LR
    Caller["Controller"] -->|Calls Proxy| Proxy["Spring AOP Proxy (@Transactional)"]
    Proxy -->|Opens TX + Calls Target| Target["OrderService.placeOrder()"]
    Target -.->|"this.helper() bypasses proxy! (@Transactional ignored)"| Helper["Self-Invocation Trap"]
```

- **Self-Invocation Bug**: Say you call `this.saveChild()` inside the same bean. That call skips the AOP proxy. So `@Transactional(propagation = REQUIRES_NEW)` or `@Async` does **not** run. The fix is simple: move the inner method into a separate Spring bean.

## Killing Hibernate / JPA N+1 Queries

You load 50 orders with `1` query. Then you loop over `order.getItems()`, which loads lazily. That fires `50` more SQL queries! To fix it:
1. Set `spring.jpa.open-in-view=false`. Now lazy loading outside a transaction fails fast in your tests. Without it, the app quietly holds DB connections open during JSON serialization.
2. Fetch the associations you need explicitly, with `@EntityGraph` or `JOIN FETCH`:

```java
public interface OrderRepository extends JpaRepository<OrderEntity, UUID> {

    @EntityGraph(attributePaths = {"items"})
    @Query("SELECT o FROM OrderEntity o WHERE o.customerId = :customerId")
    List<OrderEntity> findWithItemsByCustomerId(@Param("customerId") UUID customerId);
}
```

## Production Spring Boot Checklist

- **Migrations**: Turn off `hibernate.ddl-auto=update` in production. Set it to `validate` instead. Then manage every table and index change with **Flyway** (`V1__init.sql`, `V2__add_outbox.sql`).
- **Actuator & Micrometer**: Expose `/actuator/health/readiness`, `/actuator/health/liveness`, and `/actuator/prometheus`. Put them on a separate management port, or on a restricted internal network.

## Recommended Sources

- [Spring Boot Official Reference Documentation](https://docs.spring.io/spring-boot/reference/index.html)
- [Baeldung — Spring Transaction & Hibernate N+1 Guide](https://www.baeldung.com/spring-hibernate-n1-problem)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('java-virtual-threads-deep-dive', 'Java Virtual Threads (Project Loom) Deep Dive: Carrier Threads, Pinning & Throughput', 'How JVM virtual threads separate concurrency from OS threads, when pinning happens on synchronized blocks, and how to benchmark I/O-heavy microservices.', 'java', '["java","jvm","concurrency","virtual-threads"]', NULL, 'published', '2026-11-24T14:20:00.000Z', '2026-11-29T08:15:00.000Z', 3, '["Diagram","Code"]', 1, NULL, NULL, 'en', NULL, NULL, NULL, 0, 'For twenty years, you had two ways to scale blocking Java services. You could tune platform thread pools (`200` Tomcat threads). Or you could rewrite simple imperative code into reactive `Mono`/`Flux` chains. Java 21 added virtual threads. They bring lightweight `M:N` user-mode scheduling right into the JVM.

## How Virtual Threads Schedule onto Carrier Threads

Every platform thread wraps one OS kernel thread (`1:1`). Each one uses about 1 MB of native stack memory. Virtual threads are different. They live as lightweight continuation objects on the Java heap. They mount onto a `ForkJoinPool` of carrier threads only while they are actually computing.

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

So what happens when a virtual thread calls a blocking socket read or `Thread.sleep()`? The JVM parks its stack chunk on the heap. Then it frees the carrier thread right away, so it can run another virtual thread.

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
| Memory per thread | About 1 MB native stack | A few KB heap stack chunk |
| Practical concurrency | Hundreds to low thousands | Hundreds of thousands |
| Scheduling | Preemptive, by the OS kernel | Cooperative unmount on the JVM `ForkJoinPool` |
| Best workload | Heavy CPU-bound math | Lots of concurrent network / DB I/O |
| Pooling pattern | Required (`ExecutorService` pool) | **Never pool**. Create one per task |

## Watch Out for Pinning (`synchronized` + I/O)

> [!CAUTION]
> In Java 21 to 23, there is a catch. If you hold a `synchronized` monitor lock while doing blocking I/O, the virtual thread gets pinned to its OS carrier thread. So look at hot-path `synchronized` blocks that guard network or JDBC calls. Replace them with `ReentrantLock`. (Note: Java 24, through JEP 491, fixes monitor pinning directly in the JVM.)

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
> In staging, turn on `-Djdk.tracePinnedThreads=full` or watch the `jdk.VirtualThreadPinned` JFR events. This way you catch accidental pinning before you roll out to production.
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('kubernetes-networking-cni-explained', 'Kubernetes Networking & CNI Explained: Pod-to-Pod Packet Flow', 'Follow a packet from a Pod''s veth pair through Linux network namespaces, bridge/eBPF dataplanes, and kube-proxy NAT rules until it reaches another node.', 'network', '["kubernetes","networking","linux","ebpf"]', NULL, 'published', '2026-11-20T11:10:00.000Z', '2026-11-22T15:00:00.000Z', 2, '["Diagram","Code"]', 0, NULL, NULL, 'en', NULL, NULL, NULL, 0, 'Every Kubernetes cluster promises a flat network model. Every Pod gets its own unique IP address. And Pods can talk to each other directly, without NAT. Two things keep that promise: Linux network namespaces and Container Network Interface (CNI) plugins. Once you understand how they work, you can debug packet drops in production much faster.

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

When a container starts, the kubelet calls the CNI binary (`calico`, `cilium`, `flannel`, or `aws-vpc-cni`). The CNI binary creates a virtual Ethernet (`veth`) cable. Think of it as a cable with two ends. One end sits inside the Pod''s isolated network namespace, as `eth0`. The other end stays in the host root namespace.

```bash
# Find the pod''s peer interface index inside the container
kubectl exec -it api-pod -- ip link show eth0

# Inspect host-side veth pairs & routing table on the worker node
ip route get 10.244.2.8
tcpdump -i any -nn host 10.244.2.8 and port 8080
```

## Service ClusterIP Translation: iptables vs eBPF

Say Pod A sends traffic to a Kubernetes `Service` ClusterIP (`10.96.45.12`). Here''s the thing: that IP does not exist on any physical NIC. So who handles it? Either `kube-proxy` (via `iptables`/`ipvs`) or an eBPF hook (`Cilium`). It catches the `connect()` call or the socket packets. Then it rewrites the destination to one of the healthy `EndpointSlice` IPs behind the Service.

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
> Standard `kube-proxy` iptables mode checks rules one by one ($O(N)$ per service). On clusters with thousands of services, this gets slow. If you switch to IPVS or to Cilium eBPF hash lookups, tail connection latency drops a lot.
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('kubernetes-v138-sneak-peek', 'Kubernetes v1.38 Sneak Peek', 'Kubernetes v1.38 is coming soon. Here are the planned deprecations and removals you should know about, starting with kubectl WebSocket changes.', 'devops', '["radar"]', NULL, 'published', '2026-12-04T09:32:23.185Z', '2026-12-04T09:32:23.185Z', 2, '[]', 0, NULL, NULL, 'en', NULL, 'https://kubernetes.io/blog/2026/11/23/kubernetes-v1-38-sneak-peek/', 'Kubernetes Blog', 1, '> [!NOTE]
> **Source:** [Kubernetes Blog](https://kubernetes.io/blog/2026/11/23/kubernetes-v1-38-sneak-peek/) · **Topic:** `DevOps` · **Published:** Nov 23, 2026

## Overview

The release date for Kubernetes v1.38 is getting closer. As the project grows and matures,
some features may be deprecated, removed, or replaced with better ones. This keeps the project healthy overall.
This post from the Kubernetes Blog lists some planned changes for the v1.38 release.
The release team thinks you should know about them, so you can keep maintaining your Kubernetes
environment and stay up to date. Keep in mind that this information is based on the current status
of the v1.38 release. It may change before the actual release date.

 Deprecations and removals for Kubernetes v1.38

 kubectl: WebSocket opt-out environment variables removed

 Since v1.30, kubectl uses WebSockets instead of SPDY by default for kubectl exec , attach and cp.
Since v1.31, it does the same for kubectl port-forward. The KUBECTL_REMOTE_COMMAND_WEBSOCKETS and
 KUBECTL_PORT_FORWARD_WEBSOCKETS environment variables (the summary is cut off here, so read the full article for the rest)

## Key Metadata

- **Focus Area:** DevOps
- **Detected Tags:** `DevOps`
- **Origin Link:** [Read full article on Kubernetes Blog](https://kubernetes.io/blog/2026/11/23/kubernetes-v1-38-sneak-peek/)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('molmo-3-bringing-3d-understanding-and-grounding-to-an-open-vision-language-model', 'Molmo 3: Bringing 3D understanding and grounding to an open vision-language model', 'Picked for you from the Hugging Face Blog', 'ai', '["radar"]', NULL, 'published', '2026-12-04T09:32:23.187Z', '2026-12-04T09:32:23.187Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://huggingface.co/blog/allenai/molmo3', 'Hugging Face Blog', 1, '> [!NOTE]
> **Source:** [Hugging Face Blog](https://huggingface.co/blog/allenai/molmo3) · **Topic:** `AI` · **Published:** Dec 3, 2026

## Overview

We picked this engineering article from the Hugging Face Blog for you automatically. It matches the "AI" topic you follow.

## Key Metadata

- **Focus Area:** AI
- **Detected Tags:** `AI`
- **Origin Link:** [Read full article on Hugging Face Blog](https://huggingface.co/blog/allenai/molmo3)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('network-part-1-osi-tcpip-ip-subnetting-cidr', 'Computer Networking Essentials (Part 1): OSI vs TCP/IP, IP Addressing, CIDR & NAT', 'How data gets wrapped across OSI & TCP/IP layers, how to read CIDR subnet masks, and how NAT maps private VPC IPs to the public internet.', 'network', '["networking","osi-model","tcp-ip","cidr","nat"]', NULL, 'published', '2026-12-03T06:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Computer Networking Essentials', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Every request wraps its payload in layers. First a TCP segment, then an IP packet, then an Ethernet frame (`L7 -> L4 -> L3 -> L2`). **CIDR** splits IP ranges into blocks. **NAT** maps private subnets to public gateways.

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

Take a CIDR block like `10.0.1.0/24`. The first **24 bits** are fixed. They are the network prefix. That leaves $32 - 24 = 8$ bits for hosts. So you get $2^8 = 256$ addresses in total. Cloud VPCs usually reserve 5 of them, so you can use 251 IPs. These are the common private CIDRs: `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`.

## NAT & Conntrack Essentials

A **NAT Gateway** turns a private pod or VM IP (`10.0.1.42:54321`) into its own public elastic IP (`203.0.113.5:54321`). It keeps an in-memory **conntrack** (connection tracking) table. This table remembers each mapping. So when reply packets come back, the gateway sends them to the right private host.

## Recommended Sources

- [GeeksforGeeks — Computer Network Tutorials & OSI Model](https://www.geeksforgeeks.org/computer-network-tutorials/)
- [Cloudflare Learning Center — What Is NAT & IP Addressing](https://www.cloudflare.com/learning/network-layer/what-is-the-network-layer/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('network-part-2-tcp-handshake-congestion-udp-quic', 'Computer Networking Essentials (Part 2): TCP Handshake, Congestion Control, UDP & QUIC', 'A look at TCP''s 3-way handshake, sliding window flow control, Head-of-Line blocking, and how Google''s QUIC over UDP removes HoL stalls.', 'network', '["tcp","udp","quic","networking"]', NULL, 'published', '2026-12-03T06:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Computer Networking Essentials', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** TCP gives you reliable byte streams in order (`SYN -> SYN-ACK -> ACK`). But one dropped packet stalls every stream that shares the connection. We call this **Head-of-Line blocking**. **QUIC** fixes it by building independent streams on top of UDP.

## TCP vs UDP vs QUIC

| Property | TCP | UDP | QUIC (RFC 9000) |
| :--- | :--- | :--- | :--- |
| **Connection setup** | 1-RTT (`SYN`, `SYN-ACK`, `ACK`) | No connection (0-RTT) | 1-RTT for transport and TLS 1.3 together (0-RTT on resume) |
| **Reliability & Order** | One stream, always in strict order | Best-effort datagrams, no order | Reliable and in order **for each independent stream** |
| **Head-of-Line Blocking** | Yes. 1 lost packet stalls the whole socket | None | Gone, because streams are independent |
| **Connection Migration** | Breaks if the client IP changes (Wi-Fi -> 5G) | Stateless | Uses a `Connection ID`, so it survives a Wi-Fi/5G switch |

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

- **Flow Control (`rwnd`)**: The receiver tells the sender how much free socket buffer space it has. This way, a fast sender never floods a slow consumer.
- **Congestion Control (`cwnd`)**: The sender guesses how much the network can carry (Cubic, BBR). It uses slow start, plus signals like packet loss and RTT. This keeps links from collapsing when traffic is heavy.

## Key Pitfalls & Takeaways

- **TIME_WAIT Exhaustion**: Say you close thousands of short-lived outbound TCP connections every second. Those sockets stay in `TIME_WAIT`, and you run out of ephemeral ports (port starvation). So between microservices, always use **persistent HTTP keep-alive connection pools**!

## Recommended Sources

- [Cloudflare Learning Center — What Is QUIC & TCP/UDP](https://www.cloudflare.com/learning/performance/what-is-http3/)
- [GeeksforGeeks — TCP 3-Way Handshake & Congestion Control](https://www.geeksforgeeks.org/tcp-3-way-handshake-process/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('network-part-3-dns-anycast-tls13-https', 'Computer Networking Essentials (Part 3): DNS, Anycast Routing & TLS 1.3 Handshake', 'How recursive DNS turns hostnames into IPs, how Anycast sends users to the nearest edge POP, and how TLS 1.3 gets encrypted 1-RTT handshakes.', 'network', '["dns","tls","https","anycast","security"]', NULL, 'published', '2026-12-03T06:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Computer Networking Essentials', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** DNS turns names into IPs, using layers of caches (`TTL`). **Anycast** uses BGP to send users to the closest POP, and all POPs share the same IP. **TLS 1.3** encrypts a connection in 1 round trip, with forward secrecy.

## How DNS Resolution Works

1. First, the browser checks the local OS cache and the resolver cache (`1.1.1.1` or `8.8.8.8`).
2. If the cache has no answer, the **Recursive Resolver** asks the servers in order: **Root (`.`)**, then **TLD (`.com`)**, then the **Authoritative Nameserver** for `api.example.com`.
3. These are the key DNS records: `A` (IPv4), `AAAA` (IPv6), `CNAME` (an alias, and never put it on the zone apex!), `MX` (mail), `TXT` (SPF, DKIM, or domain verification).

```mermaid
flowchart LR
    Client["Client"] --> Rec["Recursive Resolver (1.1.1.1)"]
    Rec -->|"1. Where is .com?"| Root["Root Server"]
    Rec -->|"2. Where is example.com?"| TLD["TLD Server (.com)"]
    Rec -->|"3. IP of api.example.com?"| Auth["Authoritative NS"]
```

## Anycast & TLS 1.3

- **Anycast**: Many data centers around the world announce the **exact same IP prefix** through BGP. Internet routers then send each user''s packets to the nearest edge POP in network terms. This is how Cloudflare DNS (`1.1.1.1`) works. It also helps soak up DDoS attacks across the globe.
- **TLS 1.3**: It drops the old RSA key exchange. Instead, it uses Ephemeral Diffie-Hellman (`ECDHE`), which guarantees **Perfect Forward Secrecy**. It also removes weak ciphers. And it finishes the encryption setup in **1-RTT**, compared to 2-RTT in TLS 1.2.

```bash
# Inspect live DNS & TLS handshake timing
dig +short api.cloudflare.com
curl -w "dns=%{time_namelookup}s tcp=%{time_connect}s tls=%{time_appconnect}s ttfb=%{time_starttransfer}s\n" -o /dev/null -s https://cloudflare.com
```

## Recommended Sources

- [Cloudflare Learning Center — How DNS & TLS 1.3 Work](https://www.cloudflare.com/learning/dns/what-is-dns/)
- [Cloudflare Learning Center — What Is Anycast?](https://www.cloudflare.com/learning/cdn/glossary/anycast-network/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('network-part-4-http1-http2-http3-proxies-cdn-load-balancing', 'Computer Networking Essentials (Part 4): HTTP/1.1 vs HTTP/2 vs HTTP/3, Proxies & Load Balancers', 'How HTTP grew through multiplexing and QUIC, Forward vs Reverse Proxies, CDN edge caching, and Layer 4 vs Layer 7 load balancing.', 'network', '["http2","http3","load-balancer","cdn","reverse-proxy"]', NULL, 'published', '2026-12-03T06:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'Computer Networking Essentials', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** HTTP/2 added stream multiplexing and HPACK, all over one TCP connection. **HTTP/3** moved to **QUIC/UDP** to get rid of TCP Head-of-Line stalls. Reverse Proxies and L4/L7 Load Balancers terminate TLS and spread the load across your origin servers.

## HTTP Evolution at a Glance

| Version | Transport | Multiplexing | Header Compression | Key Limitation / Breakthrough |
| :--- | :--- | :--- | :--- | :--- |
| **HTTP/1.1** | TCP | 1 active request per socket (browsers open about 6 sockets) | Plain text headers, repeated every time | Head-of-line blocking at the HTTP layer |
| **HTTP/2** | TCP | Many parallel streams on 1 TCP connection | **HPACK** binary framing | Still stalls on **TCP** Head-of-Line packet loss |
| **HTTP/3** | **QUIC (UDP)** | Independent streams that never block each other | **QPACK** | Removes TCP HoL and makes mobile handoffs faster |

```mermaid
flowchart LR
    User["Global User"] --> CDN["Edge CDN / WAF (HTTP/3)"]
    CDN -->|Cache Miss| L4["L4 LB (IP + Port Passthrough)"]
    L4 --> L7["L7 Reverse Proxy (NGINX / Envoy)"]
    L7 -->|Health-Checked Pool| Origin["Backend Pods"]
```

## Forward vs Reverse Proxy & L4 vs L7 Load Balancing

- A **Forward Proxy** sits in front of **clients**. Examples are corporate egress filtering and privacy VPNs.
- A **Reverse Proxy** sits in front of **origin servers** (NGINX, Envoy, Cloudflare). It handles TLS termination, compression, rate limiting, and routing (`/api/*` vs `/static/*`).
- An **L4 Load Balancer** looks only at IP and Port. So it can push a huge number of packets, and it never needs to decrypt TLS. An **L7 Load Balancer** reads HTTP headers, paths, and cookies. With that, it can do canary routing, sticky sessions, and retry policies.

## Key Takeaways

- Use two CDN rules together. For hashed static assets, set `Cache-Control: public, max-age=31536000, immutable`. For public APIs that you can cache, set a short `s-maxage` plus `stale-while-revalidate`.

## Recommended Sources

- [Cloudflare Learning Center — HTTP/3 & Reverse Proxies](https://www.cloudflare.com/learning/cdn/glossary/reverse-proxy/)
- [MDN Web Docs — Evolution of HTTP](https://developer.mozilla.org/en-US/docs/Web/HTTP/Basics_of_HTTP/Evolution_of_HTTP)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('new-to-the-web-platform-in-september', 'New to the web platform in September', 'See some of the interesting new features that shipped in stable and beta web browsers in September 2026.', 'frontend', '["radar"]', NULL, 'published', '2026-12-04T08:37:57.091Z', '2026-12-04T08:37:57.091Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://web.dev/blog/web-platform-09-2026?hl=en', 'web.dev Engineering', 1, '> [!NOTE]
> **Source:** [web.dev Engineering](https://web.dev/blog/web-platform-09-2026?hl=en) · **Topic:** `Frontend` · **Published:** Oct 2, 2026

## Overview

What''s new in the browser this month? This web.dev post walks you through some of the interesting features that shipped in stable and beta web browsers in September 2026.

## Key Metadata

- **Focus Area:** Frontend
- **Detected Tags:** `Frontend`
- **Origin Link:** [Read full article on web.dev Engineering](https://web.dev/blog/web-platform-09-2026?hl=en)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('project-quantum-leap-cloudflare-will-be-fully-post-quantum-in-2027', 'Project Quantum Leap: Cloudflare will be fully post-quantum in 2027', 'Cloudflare moved its deadline to be fully post-quantum from 2029 to 2027, because AI-accelerated research made the move more urgent.', 'network', '["radar","cryptography","post-quantum cryptography","security"]', NULL, 'published', '2026-12-04T08:37:55.739Z', '2026-12-04T08:37:55.739Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://blog.cloudflare.com/project-quantum-leap/', 'Cloudflare Blog', 1, '> [!NOTE]
> **Source:** [Cloudflare Blog](https://blog.cloudflare.com/project-quantum-leap/) · **Topic:** `Network` · **Published:** Dec 3, 2026 · **Author:** JP Aumasson

## Overview

Cloudflare spent almost ten years helping push the industry toward post-quantum cryptography. Now, research sped up by AI has made this move even more urgent. So Cloudflare moved its deadline to be fully post-quantum. The old target was 2029. The new target is 2027.

## Key Metadata

- **Focus Area:** Network
- **Detected Tags:** `cryptography`, `post-quantum cryptography`, `security`
- **Origin Link:** [Read full article on Cloudflare Blog](https://blog.cloudflare.com/project-quantum-leap/)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('show-hn-antfly-distributed-multimodal-search-and-memory-and-graphs-in-go', 'Show HN: Antfly: Distributed, Multimodal Search and Memory and Graphs in Go', 'A popular engineering discussion on Hacker News (107 points, 40 comments). Picked automatically with the Algolia HN API.', 'data-structures', '["radar","hacker-news","engineering"]', NULL, 'published', '2026-12-04T08:39:41.086Z', '2026-12-04T08:39:41.086Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://github.com/antflydb/antfly', 'Hacker News · Systems', 1, '> [!NOTE]
> **Source:** [Hacker News · Systems](https://github.com/antflydb/antfly) · **Topic:** `Data Structures` · **Published:** Mar 17, 2026 · **Author:** kingcauchy

## Overview

This is a popular engineering discussion on Hacker News right now (107 points, 40 comments). We picked it for you automatically with the Algolia HN API.

## Key Metadata

- **Focus Area:** Data Structures
- **Detected Tags:** `hacker-news`, `engineering`
- **Origin Link:** [Read full article on Hacker News · Systems](https://github.com/antflydb/antfly)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('show-hn-minikv-distributed-key-value-and-object-store-in-rust-raft-s3-api', 'Show HN: Minikv – Distributed key-value and object store in Rust (Raft, S3 API)', 'A popular engineering discussion on Hacker News (71 points, 38 comments). Picked automatically with the Algolia HN API.', 'system-design', '["radar","hacker-news","engineering"]', NULL, 'published', '2026-12-04T12:11:45.754Z', '2026-12-04T12:11:45.754Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://github.com/whispem/minikv', 'Hacker News · Systems', 1, '> [!NOTE]
> **Source:** [Hacker News · Systems](https://github.com/whispem/minikv) · **Topic:** `System Design` · **Published:** Feb 3, 2026 · **Author:** whispem

## Overview

This is a popular engineering discussion on Hacker News right now (71 points, 38 comments). We picked it for you automatically with the Algolia HN API.

## Key Metadata

- **Focus Area:** System Design
- **Detected Tags:** `hacker-news`, `engineering`
- **Origin Link:** [Read full article on Hacker News · Systems](https://github.com/whispem/minikv)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('solving-multi-color-nonograms-in-ol-k-forward-backward-dp-zero-gap-color-rules-1-ply-lookahead-in-typescript', 'Solving Multi-Color Nonograms in O(L K): Forward-Backward DP, Zero-Gap Color Rules & 1-Ply Lookahead in TypeScript', 'Most Nonogram solvers online only handle one-color puzzles, and they do it by listing every possible line...', 'algorithms', '["radar","typescript","algorithms","webdev","gamedev"]', NULL, 'published', '2026-12-04T12:11:45.748Z', '2026-12-04T12:11:45.748Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://dev.to/kaiyilu/solving-multi-color-nonograms-in-olxk-forward-backward-dp-zero-gap-color-rules-1-ply-53e5', 'Dev.to · Algorithms & DS', 1, '> [!NOTE]
> **Source:** [Dev.to · Algorithms & DS](https://dev.to/kaiyilu/solving-multi-color-nonograms-in-olxk-forward-backward-dp-zero-gap-color-rules-1-ply-53e5) · **Topic:** `Algorithms` · **Published:** Dec 3, 2026 · **Author:** kaiyilu

## Overview

Most Nonogram solvers you find online only handle monochrome (one-color) puzzles. They work by listing every candidate line... The summary stops here, so read the full article for the details.

## Key Metadata

- **Focus Area:** Algorithms
- **Detected Tags:** `typescript`, `algorithms`, `webdev`, `gamedev`
- **Origin Link:** [Read full article on Dev.to · Algorithms & DS](https://dev.to/kaiyilu/solving-multi-color-nonograms-in-olxk-forward-backward-dp-zero-gap-color-rules-1-ply-53e5)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('sysdesign-part-1-estimation-latency-numbers-scaling', 'System Design Interview Roadmap (Part 1): Capacity Estimation, Latency Numbers & Scaling', 'Quick back-of-the-envelope math for QPS, storage, and bandwidth, a feel for latency at each order of magnitude, and the basics of stateless horizontal scaling.', 'system-design', '["system-design","capacity-estimation","scalability","latency"]', NULL, 'published', '2026-12-03T11:00:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'System Design Interview Roadmap', 1, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** Good system design starts with rough, order-of-magnitude estimates. Turn Daily Active Users into **QPS** (`1 day ≈ 86,400s ≈ 10^5s`). For peak spikes, multiply by `3×–5×`. And remember: RAM is about 100× faster than SSD, and about 1,000× faster than a cross-continent RTT.

## Back-of-the-Envelope Shortcuts

- **Seconds in a day**: A day has $86,400 \approx 10^5$ seconds. So $10\text{M req/day} \approx 100\text{ avg QPS}$. At peak, expect $\approx 300\text{–}500\text{ QPS}$.
- **Storage over 5 years**: Use $\text{Daily Writes} \times \text{Payload Bytes} \times 365 \times 5 \approx \text{writes/day} \times 1,825$.
- **Bandwidth**: Just multiply, $\text{QPS} \times \text{Avg Payload KB}$.

## Latency Orders of Magnitude Every Engineer Should Know

| Operation | Typical Order of Magnitude | Takeaway |
| :--- | :--- | :--- |
| L1/L2 CPU cache reference | ~1–10 nanoseconds | Contiguous arrays are much faster than pointer chasing |
| Main RAM read | ~100 nanoseconds | In-memory structures are very fast |
| Redis / Memcached network hop (same AZ) | ~0.5–1 millisecond | Great for hot read caches and rate limiters |
| NVMe SSD sequential read | ~0.1–1 millisecond | This is why commit logs (Kafka WAL) stay sequential |
| Cross-continent network round-trip | ~50–150 milliseconds | Move static and cached reads to edge CDN POPs |

```mermaid
flowchart LR
    Req["Traffic Grows 10x"] --> Stateless["Stateless Web / API Tiers (Horizontal Autoscale)"]
    Stateless --> Cache["Redis Cache + CDN Offload"]
    Cache --> DBScale["Read Replicas -> Partitioning / Sharding"]
```

## Vertical vs Horizontal Scaling

When you want to keep things simple, scale **vertically** first. For example, get a bigger DB primary. But design your API servers to be **stateless** from day one. That means no sticky local sessions. Then you can scale **horizontally** with little effort. You just add more pods behind a Load Balancer.

## Recommended Sources

- [System Design Primer — GitHub](https://github.com/donnemartin/system-design-primer)
- [ByteByteGo — Back-of-the-Envelope Estimation](https://bytebytego.com/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('sysdesign-part-2-cap-theorem-consistency-raft-consensus', 'System Design Interview Roadmap (Part 2): CAP Theorem, PACELC, Quorums & Raft', 'A clear look at CAP & PACELC trade-offs during partitions and normal operation, Dynamo-style quorums (W + R > N), and Raft leader election.', 'system-design', '["cap-theorem","raft","consensus","distributed-systems"]', NULL, 'published', '2026-12-03T11:10:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Math","Code"]', 0, 'System Design Interview Roadmap', 2, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** In distributed systems, network partitions (**P**) will happen. You can''t avoid them. So when a failure hits, a data store must choose **Consistency (CP)** or **Availability (AP)**. That''s **CAP**. And during normal operation, it must trade **Latency** against **Consistency**. That''s **PACELC**.

## CAP & PACELC Theorems

- **CP Systems** (`etcd`, `ZooKeeper`, `PostgreSQL` sync): They refuse writes on the minority side of a partition. They prefer that over returning stale or conflicting data.
- **AP Systems** (`Cassandra`, `DynamoDB` eventual): They accept writes on any node they can reach. Later, they fix conflicts with vector clocks or LWW (Last-Write-Wins).
- **PACELC**: Even when there is **no** partition (**E**lse), there is still a cost. Synchronous replication adds **L**atency to get **C**onsistency!

```mermaid
flowchart TD
    Part{"Network Partition (P)?"} -->|Yes| CP_AP{"Choose CP or AP"}
    CP_AP -- "Financial / Locks" --> CP["CP: Reject Minority Writes (etcd / Raft)"]
    CP_AP -- "Cart / Feeds" --> AP["AP: Stay Available + Reconcile Later"]
    Part -->|No Partition| LC{"Trade Latency vs Consistency"}
```

## Quorum Math & Raft Consensus

Think of a leaderless, Dynamo-style cluster. It has $N$ replicas, a write quorum $W$, and a read quorum $R$. You get a **strong read-your-write overlap** when:

$$
W + R > N
$$

(A common setting is $N=3, W=2, R=2$.) Consensus systems work differently. **etcd**, **Consul**, and **Kafka KRaft** use **Raft**. Raft splits time into numbered **terms**. In each term, nodes elect a single **Leader** by majority vote ($\lfloor N/2 \rfloor + 1$). The leader commits a log entry only after a majority of nodes have a copy of it.

## Recommended Sources

- [The Secret Lives of Data — Visual Raft Guide](https://thesecretlivesofdata.com/raft/)
- [Designing Data-Intensive Applications — Consistency & Consensus](https://dataintensive.net/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('sysdesign-part-3-snowflake-ids-distributed-locks-consistent-hashing', 'System Design Interview Roadmap (Part 3): Snowflake IDs, Consistent Hashing & Distributed Locks', 'Three core building blocks for distributed systems: 64-bit Snowflake IDs you can sort by time, Consistent Hashing rings with virtual nodes, and safe Redis fencing tokens.', 'system-design', '["consistent-hashing","snowflake-id","distributed-locks","system-design"]', NULL, 'published', '2026-12-03T11:20:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'System Design Interview Roadmap', 3, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** **Snowflake IDs** create unique 64-bit integers in time order, with no central DB as a bottleneck. **Consistent Hashing** moves only $\approx 1/N$ of the keys when you add or remove a node. **Distributed Locks** need **fencing tokens** to stay safe during GC pauses.

## 1. Snowflake 64-Bit Distributed IDs

Random UUIDv4 keys fragment your B-Tree indexes, because every insert lands in a random spot. **Snowflake** fixes this. It packs three parts into one sortable `BIGINT` (`long`): a `41-bit` millisecond timestamp, a `10-bit` worker ID, and a `12-bit` sequence per millisecond. That gives you `4,096` IDs per ms on each node. (Another option is **UUIDv7**. It gives you sortable timestamps inside standard 128-bit UUIDs.)

## 2. Consistent Hashing Ring

With modulo hashing (`hash(key) % N`), almost every key moves to a new server when $N$ changes. **Consistent Hashing** fixes that. It places both servers and keys on a `[0, 2^32 - 1]` ring. Servers use **virtual nodes**, so the load stays even. Each key belongs to the first node you meet going clockwise. So when you add a node, only $\approx 1/N$ of the keys move.

```mermaid
flowchart LR
    LockSvc["Lock Service (etcd / ZooKeeper)"] -->|"1. Grant Lease + Monotonic Token = 33"| WorkerA["Worker A"]
    WorkerA -.->|"Long GC Pause -> Lease Expires"| Storage["Storage Server"]
    LockSvc -->|"2. Grant Lease + Token = 34"| WorkerB["Worker B"]
    WorkerB -->|"Write with Token 34 -> Accepted"| Storage
    WorkerA -->|"Stale Write with Token 33 -> REJECTED!"| Storage
```

## 3. Distributed Locks & Fencing Tokens

When correctness matters, never rely only on Redis `SET key val NX PX 10000` for mutual exclusion. Here''s why. Worker A freezes in a 15-second GC pause. Its lock expires. Worker B takes the lock. Then Worker A wakes up and corrupts your storage! So always attach a **Fencing Token** that only goes up. The downstream database checks it on every write (`WHERE last_fence_token < :incoming`).

## Recommended Sources

- [Martin Kleppmann — How to Do Distributed Locking](https://martin.kleppmann.com/2016/02/08/how-to-do-distributed-locking.html)
- [ByteByteGo — Consistent Hashing Explained](https://bytebytego.com/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('sysdesign-part-4-classic-blueprints-url-shortener-feed-chat', 'System Design Interview Roadmap (Part 4): 4 Classic Blueprints (URL Shortener, Feed, Chat, Notifications)', 'Short architecture blueprints and trade-offs for the 4 most common system design interviews: URL Shortener, Social Feed, Chat, and Notification Engine.', 'system-design', '["system-design","architecture","interview","blueprints"]', NULL, 'published', '2026-12-03T11:30:00.000Z', '2026-12-04T13:30:00.000Z', 2, '["Diagram","Code"]', 0, 'System Design Interview Roadmap', 4, 'en', NULL, NULL, NULL, 0, '> [!NOTE]
> **TL;DR:** System design interviews test how clearly you explain trade-offs. They don''t test memorization. For these 4 classic architectures, know the read/write ratio skew, the fan-out strategies, stateful vs stateless tiers, and how each one survives failures.

## Blueprint Comparison Matrix

| System | Primary Bottleneck | Key Architectural Choice | Core Storage / Transport |
| :--- | :--- | :--- | :--- |
| **1. URL Shortener** | Redirects, with 100:1 more reads than writes | Snowflake or Counter ID encoded in Base62 (`7 chars` -> `62^7 ≈ 3.5T` URLs), plus a `301`/`302` cache | Redis hot cache + Postgres/DynamoDB |
| **2. Social News Feed** | Fan-out spikes when celebrities post | **Hybrid Fan-Out**: push on write for normal users (`<10k` followers), pull on read for celebrities | Redis Timeline ZSETs + Kafka fan-out workers |
| **3. Real-Time Chat** | Long-lived stateful sockets and delivery order | WebSocket Gateways, found through a Redis session registry (`userId -> gatewayPod`), plus a sequence ID for each chat | WebSockets + Kafka + Cassandra/Postgres |
| **4. Notification System** | Third-party rate limits and bursts | One queue per channel (**Email / SMS / Push**), DLQ retries, and a store for user preferences and dedup | Kafka/RabbitMQ + Redis dedup + Provider Adapters |

```mermaid
flowchart LR
    Post["New Post Created"] --> Check{"Author Followers > 10k?"}
    Check -- "No (Normal User)" --> Push["Fan-Out on Write -> Push to Follower Redis Timelines"]
    Check -- "Yes (Celebrity)" --> Pull["Skip Fan-Out -> Merge Dynamically on Reader Fetch"]
```

## Interview Delivery Checklist (45-Minute Framework)

1. **Clarify Scope & Estimations (5m)**: Ask about QPS, the read/write ratio, the latency SLA, and durability needs.
2. **High-Level Diagram & APIs (10m)**: Define clean REST, gRPC, or WebSocket contracts. Then sketch the core data model.
3. **Deep Dives on Bottlenecks (20m)**: Talk about partitioning, caching, handling hot keys, idempotency, and Outbox/DLQs.
4. **Failures & Observability (10m)**: Ask yourself: what breaks if Redis, Kafka, or one AZ goes down?

## Recommended Sources

- [System Design Primer — Classic Solutions](https://github.com/donnemartin/system-design-primer)
- [ByteByteGo — System Design Interview Guides](https://bytebytego.com/)
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('the-evolution-of-etcd-storage-a-distributed-etc-in-ram-v01-v04', 'The Evolution of etcd Storage: A Distributed /etc in RAM (v0.1 - v0.4)', 'How CoreOS''s small config workload shaped etcd''s first storage engine: an in-memory directory tree, goraft consensus, JSON snapshots, and the limits that led to etcd v2.', 'database', '["radar","etcd","distributedsystems","database","storage"]', NULL, 'published', '2026-12-04T09:32:23.190Z', '2026-12-04T09:32:23.190Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://dev.to/frosnerd/the-evolution-of-etcd-storage-a-distributed-etc-in-ram-v01-v04-3d3o', 'Dev.to · Database', 1, '> [!NOTE]
> **Source:** [Dev.to · Database](https://dev.to/frosnerd/the-evolution-of-etcd-storage-a-distributed-etc-in-ram-v01-v04-3d3o) · **Topic:** `Database` · **Published:** Nov 28, 2026 · **Author:** Frank Rosner

## Overview

CoreOS needed to store small config files. That workload shaped etcd''s very first storage engine. In this post, Frank Rosner walks through its parts: an in-memory directory tree, goraft for consensus, and JSON snapshots. He also covers the limits of this design, and how they led to etcd v2.

## Key Metadata

- **Focus Area:** Database
- **Detected Tags:** `etcd`, `distributedsystems`, `database`, `storage`
- **Origin Link:** [Read full article on Dev.to · Database](https://dev.to/frosnerd/the-evolution-of-etcd-storage-a-distributed-etc-in-ram-v01-v04-3d3o)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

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
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('transformer-attention-math-explained', 'Transformer Self-Attention Math Explained: From QKV Matrices to KV-Cache', 'We build scaled dot-product attention step by step, see why the √d_k scaling factor stops softmax saturation, and look at how LLM inference uses a KV-cache.', 'ai', '["ai","transformers","llm","deep-learning"]', NULL, 'published', '2026-11-10T16:00:00.000Z', '2026-11-12T09:00:00.000Z', 2, '["Diagram","Math","Code"]', 0, NULL, NULL, 'en', NULL, NULL, NULL, 0, 'Modern Large Language Models are built on the Transformer decoder block. Its core building block is **Multi-Head Self-Attention**. RNNs process tokens one after another. Attention works differently. It compares all tokens with each other in parallel, to find how they relate in context.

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
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('varlock-is-joining-cloudflare', 'Varlock is joining Cloudflare', 'Varlock is joining Cloudflare to add schema validation and security guardrails to environment variables, and to build open standards that protect secrets.', 'network', '["radar","acquisitions","cloudflare workers","developer platform","security"]', NULL, 'published', '2026-12-04T08:39:41.089Z', '2026-12-04T08:39:41.089Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://blog.cloudflare.com/varlock-joins-cloudflare/', 'Cloudflare Blog', 1, '> [!NOTE]
> **Source:** [Cloudflare Blog](https://blog.cloudflare.com/varlock-joins-cloudflare/) · **Topic:** `Network` · **Published:** Dec 2, 2026 · **Author:** Theo Ephraim

## Overview

Varlock is joining Cloudflare. The goal is to bring structured schema validation and security guardrails to environment variables. Together, the two teams are building open standards to protect secrets. This covers local development, production, and AI workflows.

## Key Metadata

- **Focus Area:** Network
- **Detected Tags:** `acquisitions`, `cloudflare workers`, `developer platform`, `security`
- **Origin Link:** [Read full article on Cloudflare Blog](https://blog.cloudflare.com/varlock-joins-cloudflare/)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');
INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES ('welcome-qwen-4-cutting-edge-intelligence-on-device', 'Welcome Qwen 4: Cutting-edge intelligence on-device', 'Picked for you from the Hugging Face Blog', 'ai', '["radar"]', NULL, 'published', '2026-12-04T08:37:57.090Z', '2026-12-04T08:37:57.090Z', 1, '[]', 0, NULL, NULL, 'en', NULL, 'https://huggingface.co/blog/qwen4', 'Hugging Face Blog', 1, '> [!NOTE]
> **Source:** [Hugging Face Blog](https://huggingface.co/blog/qwen4) · **Topic:** `AI` · **Published:** Dec 4, 2026

## Overview

We picked this engineering article from the Hugging Face Blog for you automatically. It matches the "AI" topic you follow.

## Key Metadata

- **Focus Area:** AI
- **Detected Tags:** `AI`
- **Origin Link:** [Read full article on Hugging Face Blog](https://huggingface.co/blog/qwen4)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
');

INSERT OR IGNORE INTO books (slug, title, subtitle, description, category, tags_json, cover_image, accent_color, status, created_at, updated_at, chapter_order_json) VALUES ('java-backend-handbook', 'Java Backend Engineering Handbook', 'From JVM Memory Internals & GC Tuning to High-Throughput Concurrency', 'A practical engineering reference covering heap vs metaspace, G1 & ZGC garbage collection, and production concurrency patterns in modern Java.', 'java', '["java","jvm","gc","concurrency","backend"]', NULL, '#DC2626', 'published', '2026-11-15T10:00:00.000Z', '2026-11-30T14:00:00.000Z', '[]');
INSERT OR IGNORE INTO book_chapters (book_slug, slug, title, part, chapter_order, excerpt, status, created_at, updated_at, reading_time, badges_json, content) VALUES ('java-backend-handbook', '01-jvm-memory-model', 'JVM Runtime Memory Architecture & Object Allocation', 'Part I: JVM Foundations', 1, 'How Heap generations, Thread Stacks, Metaspace, and TLABs work together when a Java microservice handles requests.', 'published', '2026-11-15T10:05:00.000Z', '2026-11-15T10:05:00.000Z', 2, '["Diagram","Code"]', 'Think about any performance problem or OutOfMemory incident in a Java service. In the end, it always comes back to one question: where does the data live inside the JVM process? There are four main places. They are the **Heap**, **Metaspace**, **Thread Stacks**, and **Off-Heap Direct Buffers**.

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

Say your service runs 64 threads that all create objects on the heap. You don''t want them all fighting for one global lock. So the JVM gives each thread its own private area inside Eden space. We call it a **Thread-Local Allocation Buffer (TLAB)**. Because of this, `new OrderDTO()` runs as a single pointer bump (`top += size`). No lock is needed.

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
> Never set `-Xmx` to 100% of your Kubernetes pod memory limit. Leave 25–30% extra room for Metaspace, thread stacks, the JIT code cache, and Netty off-heap buffers. If you skip this step, the Linux OOM killer can suddenly stop your JVM.

```bash
java \
  -XX:InitialRAMPercentage=50.0 \
  -XX:MaxRAMPercentage=70.0 \
  -XX:+ExitOnOutOfMemoryError \
  -jar service.jar
```
');
INSERT OR IGNORE INTO book_chapters (book_slug, slug, title, part, chapter_order, excerpt, status, created_at, updated_at, reading_time, badges_json, content) VALUES ('java-backend-handbook', '02-garbage-collection-tuning', 'Garbage Collection Tuning: G1GC vs Generational ZGC', 'Part I: JVM Foundations', 2, 'How to choose between G1GC, built for throughput, and Generational ZGC, with sub-millisecond pauses, for APIs where latency matters.', 'published', '2026-11-16T10:00:00.000Z', '2026-11-16T10:00:00.000Z', 1, '["Diagram","Code"]', 'In the past, you had to choose: a huge heap or low P99 latency. Modern JVM garbage collectors give you both. There is one condition, though. You must pick the collector that matches your workload.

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
| Usual pause target | 50ms – 200ms | < 1ms |
| Best heap size range | 4 GB – 64 GB | 8 GB – multi-TB |
| CPU overhead | Low | Slightly higher (load barriers) |
| Safety during allocation spikes | Evacuation failure can happen | Moves objects concurrently (concurrent relocation) |

> [!TIP]
> Don''t start by changing low-level survivor ratios. First, measure your allocation rate (`MB/sec`) with Java Flight Recorder (JFR). Then cut the temporary DTOs you don''t need. This almost always helps more than small tweaks to GC flags.
');
INSERT OR IGNORE INTO book_chapters (book_slug, slug, title, part, chapter_order, excerpt, status, created_at, updated_at, reading_time, badges_json, content) VALUES ('java-backend-handbook', '03-concurrency-and-virtual-threads', 'Structured Concurrency & Backpressure in Production Services', 'Part II: High-Throughput Concurrency', 3, 'How to combine bounded semaphores, timeouts, and structured task scopes, so a slow downstream service cannot use up all your upstream connections.', 'published', '2026-11-18T11:00:00.000Z', '2026-11-18T11:00:00.000Z', 1, '["Diagram","Code"]', 'With virtual threads, you can start a million concurrent tasks at very low cost. This brings a new risk. You need explicit **backpressure**, a way to slow down or reject work when downstream is full. Without it, your API can flood a PostgreSQL connection pool or an external payment gateway in milliseconds.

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
> Always set strict timeouts on every hop (`connectTimeout`, `readTimeout`, JDBC `statement_timeout`). Waits with no limit let a small slowdown spread until threads and sockets run out.
');
INSERT OR IGNORE INTO books (slug, title, subtitle, description, category, tags_json, cover_image, accent_color, status, created_at, updated_at, chapter_order_json) VALUES ('system-design-field-guide', 'System Design Field Guide', 'Networking, Distributed Caching, Sharding & Replication Trade-offs', 'Structured architecture notes covering edge networking, Redis caching topologies, consistent hashing, and relational database scaling.', 'system-design', '["system-design","networking","redis","sharding","infra"]', NULL, '#059669', 'published', '2026-11-12T09:00:00.000Z', '2026-12-02T09:00:00.000Z', '[]');
INSERT OR IGNORE INTO book_chapters (book_slug, slug, title, part, chapter_order, excerpt, status, created_at, updated_at, reading_time, badges_json, content) VALUES ('system-design-field-guide', '01-networking-tcp-http-load-balancing', 'Networking Foundations: TCP, TLS, HTTP/3 & Load Balancing', 'Part I: Core Infrastructure', 1, 'Follow a connection from DNS lookup and the TLS 1.3 1-RTT handshake all the way through L4 and L7 load balancers.', 'published', '2026-11-12T09:10:00.000Z', '2026-11-12T09:10:00.000Z', 2, '["Diagram","Code"]', 'Every distributed system runs over a network. That network can drop packets, send them twice, or deliver them in the wrong order. Do you want low tail latency for users around the world? Then you need to understand two basics. The first is L4 vs L7 routing. The second is how much each handshake costs.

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
| What it looks at | IP + Port (5-tuple) | Headers, Cookies, URL Path, JWT |
| Throughput | Millions of PPS (kernel/eBPF/DPDK) | Lower (it ends TLS & parses HTTP) |
| Connection reuse | Passes the connection through | Shares HTTP/2 & HTTP/3 pools (multiplexing) |
| Routing features | Health checks + weighted round-robin | Canary splits, rate limits, retries |

## Connection Handshake Budget

With TCP + TLS 1.2, opening a new connection costs **3 round trips** ($1\text{ RTT TCP} + 2\text{ RTT TLS}$). If you move to **TLS 1.3**, the TLS part drops to $1\text{ RTT}$. With session resumption, it can even be $0\text{ RTT}$. **HTTP/3 (QUIC)** helps too. It removes TCP head-of-line blocking (one lost packet holding up the rest) on lossy mobile links.

> [!NOTE]
> Always keep long-lived HTTP/2 or gRPC connection pools between your L7 proxy and your internal backend services. This way, internal RPCs pay $0$ handshake cost.
');
INSERT OR IGNORE INTO book_chapters (book_slug, slug, title, part, chapter_order, excerpt, status, created_at, updated_at, reading_time, badges_json, content) VALUES ('system-design-field-guide', '02-caching-strategies-and-redis', 'Caching Strategies, Cache Stampede & Redis Topologies', 'Part II: Data & Scale', 2, 'Cache-aside vs write-through, how to protect hot keys with singleflight, and consistent hashing across Redis shards.', 'published', '2026-11-13T09:10:00.000Z', '2026-11-13T09:10:00.000Z', 2, '["Diagram","Math","Code"]', 'A cache turns a disk query that takes milliseconds into a memory read that takes less than one. But there is a catch. Bad invalidation, or many keys expiring at once, can take down the very database the cache was supposed to protect.

## Cache-Aside with Singleflight Protection

Picture a popular key that expires at peak traffic. Now 500 concurrent requests miss the cache at the same time. All of them hit the primary database hard. We call this a **thundering herd / cache stampede**. The fix is to group concurrent misses for the same key (`singleflight`). Then only one backend worker queries the database.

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

A batch backfill can insert thousands of keys at once. Without jitter, they all expire in the same second. Random jitter spreads them out:

$$
\text{TTL}_{\text{effective}} = \text{TTL}_{\text{base}} + \text{Uniform}(0, 0.2 \cdot \text{TTL}_{\text{base}})
$$

> [!TIP]
> Some read-heavy endpoints can accept data that is a few seconds old. For these, use **stale-while-revalidate** together with a background refresh. This way, users never see latency spikes from cache misses.
');
INSERT OR IGNORE INTO book_chapters (book_slug, slug, title, part, chapter_order, excerpt, status, created_at, updated_at, reading_time, badges_json, content) VALUES ('system-design-field-guide', '03-database-sharding-and-replication', 'Database Sharding, Consistent Hashing & Replication Lag', 'Part II: Data & Scale', 3, 'How to scale past a single primary node with read replicas, consistent hashing rings, and cross-shard trade-offs.', 'published', '2026-11-14T09:10:00.000Z', '2026-11-14T09:10:00.000Z', 2, '["Diagram","Code"]', 'Don''t shard a relational database too early. First, try everything else: vertical scaling, query tuning, connection pooling, caching, and read replicas. But at some point, the write throughput or the data size grows too big for one primary node. Then you need horizontal partitioning, also called **sharding**.

## Primary-Replica Replication & Read-Your-Writes

```mermaid
flowchart LR
    App[Application] -->|Writes + Critical Reads| Primary[(Primary DB)]
    Primary -->|Async WAL Stream| R1[(Read Replica 1)]
    Primary -->|Async WAL Stream| R2[(Read Replica 2)]
    App -->|Analytical / Feed Reads| R1
    App -->|Analytical / Feed Reads| R2
```

WAL streaming is asynchronous. A user updates their profile and refreshes the page right away. The read may go to a replica that is behind, and the user sees old data. There are two fixes. You can send reads for the user''s own recent writes (for ~5 seconds) back to the primary. Or you can attach an LSN/watermark token to the request.

## Consistent Hashing for Shard Placement

Simple `hash(key) % N` sharding has a big problem. When $N$ changes, almost 100% of keys must move. **Consistent hashing** fixes this. It places both shards (through virtual nodes $v$) and keys onto a ring $[0, 2^{32}-1]$. When you add a new shard, only $\approx \frac{1}{N}$ of the keys move.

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
> Cross-shard JOINs and distributed two-phase commits (`2PC`) are very bad for tail latency. So choose your shard key (`tenant_id`, `user_id`, or `workspace_id`) with care. The goal is that 99% of transactional queries stay inside a single shard.
');

INSERT OR IGNORE INTO media_items (rel_path, filename, url, type, size, created_at, title, category, description) VALUES ('images/system-architecture-sample.svg', 'system-architecture-sample.svg', '/media/images/system-architecture-sample.svg', 'image', 3615, '2026-12-13T14:07:07.948Z', 'system-architecture-sample', NULL, NULL);
INSERT OR IGNORE INTO media_items (rel_path, filename, url, type, size, created_at, title, category, description) VALUES ('documents/martin-kleppmann-designing-data-intensive-applications-oreilly-media-2017-mx8p6ivy.pdf', 'martin-kleppmann-designing-data-intensive-applications-oreilly-media-2017-mx8p6ivy.pdf', '/media/documents/martin-kleppmann-designing-data-intensive-applications-oreilly-media-2017-mx8p6ivy.pdf', 'pdf', 4377248, '2026-12-13T14:07:07.935Z', 'martin-kleppmann-designing-data-intensive-applications-oreilly-media-2017-mx8p6ivy', NULL, NULL);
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
    "https://github.com/whispem/minikv"
  ],
  "lastRunAt": "2026-12-04T12:11:45.756Z",
  "nextRunAt": "2026-12-04T18:11:45.756Z",
  "history": [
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
    },
    {
      "id": "run-1796373581097",
      "startedAt": "2026-12-04T08:39:39.417Z",
      "finishedAt": "2026-12-04T08:39:41.097Z",
      "trigger": "manual",
      "fetchedCount": 42,
      "addedCount": 5,
      "skippedCount": 10,
      "errors": [],
      "addedSlugs": [
        "show-hn-antfly-distributed-multimodal-search-and-memory-and-graphs-in-go",
        "varlock-is-joining-cloudflare",
        "engineering-ai-discover",
        "ai-coding-agents-on-amazon-ec2-mac-how-cognition-scales-devin-for-macos",
        "introducing-spring-ai-agent-type-safe-agentic-foundations-for-java-and-kotlin"
      ]
    },
    {
      "id": "run-1796373477094",
      "startedAt": "2026-12-04T08:37:56.226Z",
      "finishedAt": "2026-12-04T08:37:57.094Z",
      "trigger": "manual",
      "fetchedCount": 42,
      "addedCount": 5,
      "skippedCount": 5,
      "errors": [],
      "addedSlugs": [
        "beyond-cpu-utilization-using-psi-to-diagnose-kubernetes-resource-contention",
        "welcome-qwen-4-cutting-edge-intelligence-on-device",
        "new-to-the-web-platform-in-september",
        "i-killed-a-sqlite-writer-mid-commit-to-see-what-would-survive",
        "always-solvable-puzzle-levels-generate-the-solution-first"
      ]
    },
    {
      "id": "run-1796373475752",
      "startedAt": "2026-12-04T08:37:53.838Z",
      "finishedAt": "2026-12-04T08:37:55.752Z",
      "trigger": "manual",
      "fetchedCount": 42,
      "addedCount": 5,
      "skippedCount": 0,
      "errors": [],
      "addedSlugs": [
        "project-quantum-leap-cloudflare-will-be-fully-post-quantum-in-2027",
        "how-netflix-turns-low-fidelity-media-into-production-grade-hdr-with-glownet",
        "how-bee-implemented-zero-operator-access-for-personal-ai-on-aws",
        "a-bootiful-podcast-vaadins-leif-astrand-and-marcus-hellberg",
        "fragments-november-20"
      ]
    }
  ]
}', '2026-12-14T04:05:53.406Z');

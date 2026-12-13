---
title: What security risks come with AI-assisted development and LLM features, and how do you mitigate them?
topic: ai-dev
kind: concept
difficulty: hard
tags: [ai, security, prompt-injection, supply-chain]
order: 30
spokenAnswer: >-
  For AI coding tools, the main risks are insecure suggestions, like string-concatenated SQL or missing authorization
  checks, leaking secrets or proprietary code into prompts, and supply-chain attacks through hallucinated package names
  that attackers register, sometimes called slopsquatting. I mitigate with an approved enterprise tool that doesn't train
  on our data, secret scanning, dependency allow-lists and the same security review and scanners as for human code. If
  we build LLM features, the big one is prompt injection: untrusted content, like an email or a web page, contains
  instructions that hijack the model, especially dangerous when the model can call tools. So I treat model output as
  untrusted input, give tools least privilege, require human confirmation for sensitive actions, validate and constrain
  outputs, and never put secrets in prompts. OWASP's Top 10 for LLM applications is a good checklist.
createdAt: 2026-12-13T00:00:00.000Z
---

## Using AI coding tools

| Risk | Mitigation |
|---|---|
| Insecure code patterns | SAST in CI, security-focused review, secure-coding prompts/instructions |
| Secrets / IP in prompts | enterprise plans with no training on data, secret scanning, redaction |
| Hallucinated / typosquatted packages | dependency allow-list, verify package & publisher, lockfiles, SCA scanning |
| License contamination | license scanning, code-reference filters |
| Over-permissive agents | sandboxed environments, scoped tokens, review before push/deploy |

## Building LLM features (OWASP Top 10 for LLM apps)
- **Prompt injection** (direct & indirect): separate instructions from data, treat retrieved content as untrusted.
- **Excessive agency**: least-privilege tools, allow-listed actions, human-in-the-loop for payments/deletes/emails.
- **Insecure output handling**: never execute/render model output without validation (XSS, SQL, shell).
- **Sensitive data disclosure**: no secrets in system prompts; filter PII; tenant isolation in RAG retrieval.
- **Unbounded consumption**: rate limits, token budgets, timeouts.

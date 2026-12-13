---
title: "Zero-Trust East-West Traffic: an attacker compromises a low-privilege service inside Kubernetes. How do you stop it calling admin endpoints on the Payment Service?"
topic: observability-security
kind: concept
difficulty: hard
tags: [scenario, mtls, service-mesh, authorization, zero-trust]
order: 30
spokenAnswer: >-
  Perimeter security assumes everything inside the cluster is trusted, which is exactly what fails here. I'd give every
  workload a cryptographic identity with mutual TLS, usually through a service mesh like Istio or Linkerd using SPIFFE
  identities tied to Kubernetes service accounts. Then authorization policies at the payment service: only the checkout and
  refund services may call these paths, and admin endpoints are only reachable from the admin backend, everything else is
  denied by default. Network policies add a second layer at L3 and L4. On top of service identity, I propagate the end
  user's identity, a signed token with scopes, so the payment service checks both who is calling and on whose behalf, using
  OPA or Spring Security. Admin endpoints should be on a separate port or deployment, not exposed through the mesh at all,
  and least-privilege service accounts plus audit logs complete it.
createdAt: 2026-12-13T00:00:00.000Z
---

## Layers of defense

| Layer | Control |
|---|---|
| Identity | mTLS everywhere (mesh, SPIFFE IDs bound to service accounts) |
| Network (L3/4) | Kubernetes `NetworkPolicy` default-deny; allow only known callers |
| Service authz (L7) | mesh `AuthorizationPolicy` per path/method/caller identity |
| User authz | propagate end-user JWT (token exchange); check scopes/ownership in the service (OPA, `@PreAuthorize`) |
| Surface reduction | admin API on separate port/deployment, not routable from app namespace |
| Secrets | short-lived credentials (Vault, workload identity), no shared static keys |
| Detection | audit logs, anomaly alerts on unexpected caller→callee edges |

```yaml
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata: { name: payment-admin, namespace: payments }
spec:
  selector: { matchLabels: { app: payment } }
  action: ALLOW
  rules:
    - from: [{ source: { principals: ["cluster.local/ns/backoffice/sa/admin-api"] } }]
      to:   [{ operation: { paths: ["/admin/*"] } }]
    - from: [{ source: { principals: ["cluster.local/ns/shop/sa/checkout"] } }]
      to:   [{ operation: { methods: ["POST"], paths: ["/payments"] } }]
```

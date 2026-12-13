---
title: "Zero-Trust East-West Traffic: an attacker compromises a low-privilege service inside Kubernetes. How do you stop it calling admin endpoints on the Payment Service?"
topic: observability-security
kind: concept
difficulty: hard
tags: [scenario, mtls, service-mesh, authorization, zero-trust, kubernetes, spiffe, network-policy, istio]
order: 30
spokenAnswer: >-
  Perimeter security assumes everything inside the cluster is trusted, and that assumption is exactly what the attacker
  exploits here. So I'd make every call prove who it comes from and check it against an explicit allow list, in layers.
  First, workload identity. Every pod gets a cryptographic identity through mutual TLS, typically with a service mesh
  like Istio or Linkerd, which issues short-lived SPIFFE certificates tied to the Kubernetes service account. I enforce
  strict mTLS so plaintext calls are refused. Second, service-level authorization at the payment service, deny by
  default, then allow checkout to call POST on payments, and only the back-office admin service to reach the admin
  paths. The compromised recommendation service simply has no rule, so it gets a 403. Third, a Kubernetes NetworkPolicy
  as an independent layer at L3 and L4, so even if the mesh were bypassed, packets from that namespace never reach the
  payment pods. Fourth, the end user's identity travels with the request as a signed token, so the payment service
  checks both which service is calling and on whose behalf, with Spring Security or OPA. Finally I'd shrink the target.
  Admin endpoints live on a separate port or a separate deployment that isn't routable from application namespaces, I
  remove automounted service account tokens, use least-privilege RBAC and short-lived secrets, and alert on any new
  caller to callee edge.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Zero trust for east-west traffic means **no request is trusted because of where it comes from**. Each call must carry a verifiable **workload identity** (mTLS with SPIFFE IDs), be checked against **deny-by-default authorization** at the destination (per caller, path and method), be **independently constrained at the network layer** (NetworkPolicy), and, for user-initiated actions, carry the **end user's identity** so the service can authorise the action itself. Admin surfaces should be isolated so they aren't reachable at all from ordinary workloads. Detection (audit logs, unexpected-edge alerts) assumes that one layer will eventually fail.

## The attack

```mermaid
flowchart LR
  ATT["Attacker"] -->|"RCE via vulnerable library"| REC["recommendation pod"]
  REC -->|"curl payment:8080/admin/refunds"| PAY["payment service"]
  REC -->|"read SA token, call kube API"| K8S["Kubernetes API"]
  REC -->|"scan cluster IPs"| DB[("payments DB")]
```

In a flat cluster, any pod can reach any Service's ClusterIP on any port, DNS tells the attacker every service name, and the automounted service account token may grant API access. If the payment service trusts "internal" traffic, the admin endpoint is one `curl` away.

## Defence in depth

| Layer | Control | Stops |
|---|---|---|
| Identity | Strict mTLS, SPIFFE IDs bound to service accounts | Spoofing, plaintext sniffing, calls from non-mesh pods |
| L7 service authz | Mesh `AuthorizationPolicy`, deny by default | Recommendation calling `/admin/*` |
| L3/L4 network | `NetworkPolicy` default deny, allow known namespaces/ports | Direct pod IP access, port scanning, mesh bypass |
| User authz | Propagated JWT, scopes, ownership checks in code | Valid service acting for the wrong user |
| Surface reduction | Admin API on separate port/deployment/namespace | Exposure of admin functions at all |
| Credentials | No automounted SA tokens, least-privilege RBAC, Vault/workload identity | Lateral movement via secrets |
| Detection | Mesh telemetry, audit logs, unexpected-edge alerts | Silent abuse |

## 1. Workload identity with mTLS

Istio's control plane (istiod) acts as a CA and issues each sidecar (or ztunnel in ambient mode) an X.509 certificate whose SAN is a SPIFFE ID: `spiffe://cluster.local/ns/shop/sa/checkout`. Certificates are short-lived (24 hours by default) and rotated automatically. Enforce mTLS mesh-wide:

```yaml
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata: { name: default, namespace: istio-system }
spec:
  mtls: { mode: STRICT }     # plaintext connections are rejected
```

Identity is only as good as service-account hygiene: one service account per workload, never `default` shared by everything.

## 2. Deny-by-default authorization at the payment service

```yaml
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata: { name: deny-all, namespace: payments }
spec: {}                      # empty spec = deny everything in the namespace
---
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata: { name: payment-allow, namespace: payments }
spec:
  selector: { matchLabels: { app: payment } }
  action: ALLOW
  rules:
    - from: [{ source: { principals: ["cluster.local/ns/shop/sa/checkout"] } }]
      to:   [{ operation: { methods: ["POST"], paths: ["/payments"] } }]
    - from: [{ source: { principals: ["cluster.local/ns/shop/sa/refunds"] } }]
      to:   [{ operation: { methods: ["POST"], paths: ["/payments/*/refunds"] } }]
    - from: [{ source: { principals: ["cluster.local/ns/backoffice/sa/admin-api"] } }]
      to:   [{ operation: { paths: ["/admin/*"] } }]
      when: [{ key: request.auth.claims[roles], values: ["payments-admin"] }]
```

The last rule requires both the admin service's identity and an end-user JWT with the right role (validated by a `RequestAuthentication` resource). The compromised recommendation service matches no rule and receives a 403 from the sidecar before the request reaches the JVM.

```mermaid
sequenceDiagram
  participant R as recommendation (compromised)
  participant E as payment sidecar (Envoy)
  participant P as payment app
  R->>E: mTLS, SPIFFE ns/shop/sa/recommendation, GET /admin/refunds
  E->>E: AuthorizationPolicy: no ALLOW rule matches
  E-->>R: 403 RBAC access denied
  Note over P: request never reaches the application
```

## 3. Network policy as an independent layer

Mesh policies depend on traffic going through the mesh. If an attacker reaches a pod IP on a port excluded from interception, or the sidecar is misconfigured, a CNI-enforced NetworkPolicy still blocks it.

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: payment-ingress, namespace: payments }
spec:
  podSelector: { matchLabels: { app: payment } }
  policyTypes: [Ingress]
  ingress:
    - from:
        - namespaceSelector: { matchLabels: { kubernetes.io/metadata.name: shop } }
          podSelector: { matchExpressions: [{ key: app, operator: In, values: [checkout, refunds] }] }
        - namespaceSelector: { matchLabels: { kubernetes.io/metadata.name: backoffice } }
      ports: [{ port: 8080, protocol: TCP }]
```

Add a default-deny policy per namespace and an egress policy for sensitive namespaces too. NetworkPolicy requires a CNI that enforces it (Calico, Cilium, and so on).

## 4. End-user identity in the service

Service identity answers "which workload is calling"; the payment service must also answer "is this user allowed to do this to this resource". Propagate the user's token, ideally exchanged for a short-lived, audience-restricted token (OAuth 2.0 Token Exchange, RFC 8693) rather than forwarding the edge token everywhere.

```java
@Configuration
@EnableMethodSecurity
class SecurityConfig {
    @Bean
    SecurityFilterChain api(HttpSecurity http) throws Exception {
        return http
            .authorizeHttpRequests(a -> a
                .requestMatchers("/admin/**").hasAuthority("SCOPE_payments.admin")
                .requestMatchers(HttpMethod.POST, "/payments").hasAuthority("SCOPE_payments.write")
                .anyRequest().denyAll())
            .oauth2ResourceServer(o -> o.jwt(Customizer.withDefaults()))   // validates issuer, audience, signature
            .build();
    }
}

@Service
class RefundService {
    @PreAuthorize("hasAuthority('SCOPE_payments.admin') and @audit.reasonProvided(#cmd)")
    public Refund issue(RefundCommand cmd) { /* ... */ return null; }
}
```

Set `spring.security.oauth2.resourceserver.jwt.audiences` so a token minted for another service is rejected. For complex rules (tenant, amount limits, time of day), externalise to OPA or a policy engine.

## 5. Shrink and isolate the admin surface

- Serve admin endpoints on a **separate port** that isn't exposed by the Kubernetes Service used by apps, or better, in a **separate deployment** (`payment-admin`) in its own namespace.
- Actuator: `management.server.port` on a different port, only `health` exposed broadly, and never `heapdump` or `env` without auth.
- Require human authentication (SSO plus MFA) and a reason field for admin actions; log them immutably.

## 6. Credentials and the Kubernetes API

```yaml
spec:
  serviceAccountName: recommendation
  automountServiceAccountToken: false     # most apps never call the kube API
```

Least-privilege RBAC, no `secrets` read for app service accounts, database credentials from Vault dynamic secrets or cloud workload identity with short TTLs, and Pod Security Standards (`restricted`) to stop privilege escalation on the node.

## Production story

During a penetration test, a team found that a log-shipping sidecar in a low-value namespace could reach the payment service's Actuator on port 8081, exposing `env` with masked values but also a `loggers` endpoint that allowed raising log levels to DEBUG, which leaked request bodies. Nothing required credentials because "it's internal". Remediation: STRICT mTLS, deny-all AuthorizationPolicies per namespace, NetworkPolicies generated from observed traffic (Cilium Hubble flow logs helped build the allow list), Actuator moved to a management port reachable only from the monitoring namespace, and an alert on any new source-destination pair in the mesh telemetry.

## Common follow-ups

- **"Isn't mTLS enough?"** mTLS proves identity and encrypts; without authorization policies every identity is still allowed everywhere.
- **"Mesh vs application-level checks?"** Both. The mesh gives uniform service-to-service rules outside the code; the application enforces user and resource-level rules only it understands.
- **"What about ambient mode?"** Istio ambient uses a per-node ztunnel for L4 mTLS and identity, and optional waypoint proxies for L7 policies such as path-based rules. Path rules need a waypoint.
- **"How do you roll this out without outages?"** PERMISSIVE mTLS first, then audit-only policies (`action: AUDIT` or dry-run annotations), study the logged denials, then enforce namespace by namespace.

## Pitfalls

- A shared `default` service account, which makes identities meaningless.
- ALLOW policies without a baseline deny, or policies that match on headers an attacker controls.
- Forwarding the same broad user token to every service instead of audience-scoped tokens.
- Admin endpoints on the same port and Service as public APIs.
- Forgetting egress: a compromised pod exfiltrating to the internet.
- No alerts on denied requests; a spike of 403s from one workload is an incident signal.

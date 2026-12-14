---
title: "Zero-Trust East-West Traffic: an attacker compromises a low-privilege service inside Kubernetes. How do you stop it calling admin endpoints on the Payment Service?"
topic: observability-security
kind: concept
difficulty: hard
tags: [scenario, mtls, service-mesh, authorization, zero-trust, kubernetes, spiffe, network-policy, istio]
order: 30
spokenAnswer: >-
  Perimeter security assumes everything inside the cluster can be trusted. That assumption is exactly what the attacker
  uses here. So I make every call prove where it comes from, and I check it against an explicit allow list, in layers.
  First, workload identity. Every pod gets a cryptographic identity through mutual TLS. Usually that comes from a
  service mesh like Istio or Linkerd. It issues short-lived SPIFFE certificates tied to the Kubernetes service account.
  I enforce strict mTLS, so plaintext calls are refused. Second, service-level authorization at the payment service. I
  deny by default. Then I allow checkout to call POST on payments, and only the back-office admin service to reach the
  admin paths. The compromised recommendation service has no rule, so it gets a 403. Third, a Kubernetes NetworkPolicy
  as an independent layer at L3 and L4. Even if someone got around the mesh, packets from that namespace never reach the
  payment pods. Fourth, the end user's identity travels with the request as a signed token. So the payment service
  checks both which service is calling and on whose behalf, with Spring Security or OPA. Finally, I shrink the target.
  Admin endpoints live on a separate port, or in a separate deployment that app namespaces can't route to. I remove
  automounted service account tokens. I use least-privilege RBAC and short-lived secrets. And I alert on any new caller
  to callee edge.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Zero trust for east-west traffic means **no request is trusted because of where it comes from**. Each call must meet four rules. It carries a **workload identity** you can verify (mTLS with SPIFFE IDs). It is checked against **deny-by-default authorization** at the destination, per caller, path, and method. It is **constrained again, on its own, at the network layer** (NetworkPolicy). And for actions a user started, it carries the **end user's identity**, so the service can authorize the action itself. Admin surfaces should be isolated, so ordinary workloads can't reach them at all. Detection (audit logs, alerts on unexpected edges) assumes that one layer will fail sooner or later.

## The attack

```mermaid
flowchart LR
  ATT["Attacker"] -->|"RCE via vulnerable library"| REC["recommendation pod"]
  REC -->|"curl payment:8080/admin/refunds"| PAY["payment service"]
  REC -->|"read SA token, call kube API"| K8S["Kubernetes API"]
  REC -->|"scan cluster IPs"| DB[("payments DB")]
```

In a flat cluster, any pod can reach any Service's ClusterIP on any port. DNS tells the attacker every service name. And the automounted service account token may grant API access. If the payment service trusts "internal" traffic, the admin endpoint is one `curl` away.

## Defense in depth

| Layer | Control | Stops |
|---|---|---|
| Identity | Strict mTLS, SPIFFE IDs bound to service accounts | Spoofing, plaintext sniffing, calls from pods outside the mesh |
| L7 service authz | Mesh `AuthorizationPolicy`, deny by default | Recommendation calling `/admin/*` |
| L3/L4 network | `NetworkPolicy` with default deny; allow only known namespaces and ports | Direct pod IP access, port scans, going around the mesh |
| User authz | Propagated JWT, scopes, ownership checks in code | A valid service acting for the wrong user |
| Surface reduction | Admin API on a separate port, deployment, or namespace | Any exposure of admin functions |
| Credentials | No automounted SA tokens, least-privilege RBAC, Vault/workload identity | Lateral movement through secrets |
| Detection | Mesh telemetry, audit logs, alerts on unexpected edges | Silent abuse |

## 1. Workload identity with mTLS

Istio's control plane (istiod) acts as a CA. It gives each sidecar (or the ztunnel in ambient mode) an X.509 certificate. The certificate's SAN is a SPIFFE ID: `spiffe://cluster.local/ns/shop/sa/checkout`. Certificates are short-lived (24 hours by default) and rotate automatically. Enforce mTLS across the whole mesh:

```yaml
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata: { name: default, namespace: istio-system }
spec:
  mtls: { mode: STRICT }     # plaintext connections are rejected
```

Identity is only as good as your service-account hygiene. Use one service account per workload. Never let everything share `default`.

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

The last rule needs two things: the admin service's identity, and an end-user JWT with the right role (checked by a `RequestAuthentication` resource). The compromised recommendation service matches no rule. It gets a 403 from the sidecar before the request ever reaches the JVM.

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

Mesh policies only work if traffic goes through the mesh. Say an attacker reaches a pod IP on a port that is excluded from interception. Or the sidecar is misconfigured. A NetworkPolicy enforced by the CNI still blocks the traffic.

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

Add a default-deny policy for each namespace. Add an egress policy for sensitive namespaces too. NetworkPolicy needs a CNI that enforces it (Calico, Cilium, and so on).

## 4. End-user identity in the service

Service identity answers "which workload is calling?". The payment service must also answer "is this user allowed to do this to this resource?". So pass the user's token along. Ideally, exchange it for a short-lived token limited to one audience (OAuth 2.0 Token Exchange, RFC 8693). Don't forward the edge token everywhere.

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

Set `spring.security.oauth2.resourceserver.jwt.audiences`, so a token made for another service is rejected. For complex rules (tenant, amount limits, time of day), move the logic out to OPA or another policy engine.

## 5. Shrink and isolate the admin surface

- Serve admin endpoints on a **separate port** that the Kubernetes Service used by apps doesn't expose. Even better, put them in a **separate deployment** (`payment-admin`) in its own namespace.
- Actuator: put `management.server.port` on a different port. Expose only `health` widely. Never expose `heapdump` or `env` without auth.
- Require human login (SSO plus MFA) and a reason field for admin actions. Log them in a way that can't be changed.

## 6. Credentials and the Kubernetes API

```yaml
spec:
  serviceAccountName: recommendation
  automountServiceAccountToken: false     # most apps never call the kube API
```

Use least-privilege RBAC. App service accounts get no `secrets` read. Get database credentials from Vault dynamic secrets, or from cloud workload identity with short TTLs. And apply Pod Security Standards (`restricted`) to stop privilege escalation on the node.

## Production story

During a penetration test, a team made a discovery. A log-shipping sidecar in a low-value namespace could reach the payment service's Actuator on port 8081. That exposed `env`, with masked values. But it also exposed a `loggers` endpoint that let anyone raise log levels to DEBUG, which leaked request bodies. Nothing needed credentials, because "it's internal". The fix: STRICT mTLS, deny-all AuthorizationPolicies per namespace, and NetworkPolicies generated from observed traffic (Cilium Hubble flow logs helped build the allow list). Actuator moved to a management port that only the monitoring namespace could reach. And they added an alert on any new source-destination pair in the mesh telemetry.

## Common follow-ups

- **"Isn't mTLS enough?"** mTLS proves identity and encrypts traffic. But without authorization policies, every identity is still allowed everywhere.
- **"Mesh vs application-level checks?"** Both. The mesh gives you the same service-to-service rules everywhere, outside the code. The application enforces user-level and resource-level rules that only it understands.
- **"What about ambient mode?"** Istio ambient uses a ztunnel on each node for L4 mTLS and identity. Optional waypoint proxies handle L7 policies, such as path-based rules. Path rules need a waypoint.
- **"How do you roll this out without outages?"** Start with PERMISSIVE mTLS. Then add audit-only policies (`action: AUDIT` or dry-run annotations). Study the logged denials. Then enforce, one namespace at a time.

## Pitfalls

- A shared `default` service account, which makes identities meaningless.
- ALLOW policies with no baseline deny, or policies that match on headers an attacker controls.
- Forwarding the same broad user token to every service, instead of tokens scoped to one audience.
- Admin endpoints on the same port and Service as public APIs.
- Forgetting egress: a compromised pod can send data out to the internet.
- No alerts on denied requests. A spike of 403s from one workload is a sign of an incident.

export interface DiagramTemplate {
  id: string;
  label: string;
  description: string;
  code: string;
}

export const DIAGRAM_TEMPLATES: DiagramTemplate[] = [
  {
    id: "flowchart",
    label: "Flowchart / Decision Flow",
    description: "Request routing, caching, or algorithmic decision path",
    code: `\`\`\`mermaid
flowchart TD
    A[Incoming Request] --> B{Cache Hit?}
    B -- Yes --> C[Return Cached Response]
    B -- No --> D[Query Primary Database]
    D --> E[Populate Redis TTL=60s]
    E --> F[Return Fresh Response]
\`\`\``,
  },
  {
    id: "sequence",
    label: "Sequence Diagram",
    description: "Service-to-service interaction timeline",
    code: `\`\`\`mermaid
sequenceDiagram
    autonumber
    participant Client
    participant Gateway as API Gateway
    participant Service as Order Service
    participant DB as PostgreSQL

    Client->>Gateway: POST /api/orders
    Gateway->>Service: Forward authenticated request
    Service->>DB: BEGIN & INSERT order
    DB-->>Service: Commit OK
    Service-->>Gateway: 201 Created
    Gateway-->>Client: JSON response
\`\`\``,
  },
  {
    id: "architecture",
    label: "System Architecture / Infra",
    description: "Load balancer, microservices, cache, queue, and storage",
    code: `\`\`\`mermaid
flowchart LR
    Client([Browser / Mobile]) --> CDN[Cloudflare CDN]
    CDN --> LB[Load Balancer]
    LB --> API1[API Pod 1]
    LB --> API2[API Pod 2]
    API1 --> Redis[(Redis Cluster)]
    API2 --> Redis
    API1 --> Kafka[[Kafka Event Bus]]
    Kafka --> Worker[Async Worker]
    Worker --> PG[(PostgreSQL Primary)]
    PG --> Replica[(Read Replica)]
\`\`\``,
  },
  {
    id: "er",
    label: "Database ER Diagram",
    description: "Entities, primary keys, and relationships",
    code: `\`\`\`mermaid
erDiagram
    USERS ||--o{ ORDERS : places
    ORDERS ||--|{ ORDER_ITEMS : contains
    PRODUCTS ||--o{ ORDER_ITEMS : referenced_in

    USERS {
        uuid id PK
        string email UK
        timestamp created_at
    }
    ORDERS {
        uuid id PK
        uuid user_id FK
        string status
        bigint total_cents
    }
    ORDER_ITEMS {
        uuid id PK
        uuid order_id FK
        uuid product_id FK
        int quantity
    }
\`\`\``,
  },
  {
    id: "state",
    label: "State Machine",
    description: "Order, job, or distributed workflow states",
    code: `\`\`\`mermaid
stateDiagram-v2
    [*] --> Pending
    Pending --> Processing : Worker Claimed
    Processing --> Completed : Ack Success
    Processing --> Retrying : Transient Error
    Retrying --> Processing : Backoff Elapsed
    Retrying --> DeadLetter : Max Retries Exceeded
    Completed --> [*]
    DeadLetter --> [*]
\`\`\``,
  },
  {
    id: "tree",
    label: "Tree / Algorithm Graph",
    description: "Binary search tree, trie, or DAG traversal",
    code: `\`\`\`mermaid
graph TD
    Root((40)) --> L1((20))
    Root --> R1((60))
    L1 --> L2((10))
    L1 --> R2((30))
    R1 --> L3((50))
    R1 --> R3((70))
\`\`\``,
  },
];

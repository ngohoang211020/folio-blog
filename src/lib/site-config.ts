import type { Category } from "./types";

export const SITE_CONFIG = {
  name: "Folio",
  tagline: "Engineering Notebooks, Systems Books & Technical Essays",
  description:
    "Personal Medium-style technical blog and structured GitBook-style engineering library covering Backend, Frontend, DevOps, Networking, Infra, AI, Java, Databases, Data Structures & Algorithms.",
  author: {
    name: "Hoang Ngo",
    handle: "@hoangngo",
    role: "Systems & Backend Engineer",
    bio: "Writing about distributed systems, JVM internals, databases, networking, infrastructure, and algorithms.",
  },
} as const;

/**
 * Site owner(s): the only accounts that see the Topic Radar / Interview Radar
 * and can edit content. Override with FOLIO_ADMIN_USERNAMES (comma-separated).
 */
export const OWNER_USERNAMES = ["hoangngo"];

export const DEFAULT_CATEGORIES: Category[] = [
  {
    slug: "backend",
    name: "Backend",
    description: "APIs, microservices, rate limiting, messaging, and server architecture.",
    color: "#059669",
    icon: "server",
  },
  {
    slug: "frontend",
    name: "Frontend",
    description: "React, Next.js, rendering internals, state management, and web performance.",
    color: "#2563EB",
    icon: "layout",
  },
  {
    slug: "devops",
    name: "DevOps",
    description: "CI/CD pipelines, containers, observability, and deployment automation.",
    color: "#EA580C",
    icon: "container",
  },
  {
    slug: "network",
    name: "Network",
    description: "TCP/IP, HTTP/3, DNS, load balancing, CNI, and packet flow analysis.",
    color: "#0891B2",
    icon: "network",
  },
  {
    slug: "infra",
    name: "Infra",
    description: "Kubernetes, Terraform, cloud architecture, and high-availability systems.",
    color: "#4F46E5",
    icon: "cloud",
  },
  {
    slug: "ai",
    name: "AI",
    description: "LLMs, transformers, attention mechanisms, RAG, and inference systems.",
    color: "#9333EA",
    icon: "sparkles",
  },
  {
    slug: "java",
    name: "Java",
    description: "JVM internals, garbage collection, virtual threads, Spring, and concurrency.",
    color: "#DC2626",
    icon: "coffee",
  },
  {
    slug: "database",
    name: "Database",
    description: "Storage engines, B-Trees, LSM-Trees, transactions, indexing, and sharding.",
    color: "#0D9488",
    icon: "database",
  },
  {
    slug: "data-structures",
    name: "Data Structures",
    description: "Trees, tries, bloom filters, skip lists, graphs, and memory layouts.",
    color: "#D97706",
    icon: "binary",
  },
  {
    slug: "algorithms",
    name: "Algorithms",
    description: "Graph traversal, dynamic programming, consensus, and complexity analysis.",
    color: "#BE185D",
    icon: "git-branch",
  },
  {
    slug: "system-design",
    name: "System Design",
    description: "Large-scale distributed architectures, caching, partitioning, and trade-offs.",
    color: "#334155",
    icon: "blocks",
  },
  {
    slug: "english",
    name: "English",
    description: "Vocabulary, grammar, IELTS, reading books, and language learning notes.",
    color: "#0284C7",
    icon: "languages",
  },
];

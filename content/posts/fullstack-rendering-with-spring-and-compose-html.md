---
title: Fullstack rendering with Spring and Compose HTML
excerpt: >-
  In the last few months, I have been exploring a new way to render web pages in
  Spring applications with Compose HTML in collaboration with JetBrains, who
  recently shared their side
category: frontend
tags:
  - radar
status: published
lang: en
sourceUrl: >-
  https://spring.io/blog/2026/12/08/fullstack-rendering-with-spring-and-compose-html
sourceName: Spring Engineering Blog
autoFetched: true
createdAt: '2026-12-08T15:14:27.402Z'
updatedAt: '2026-12-08T15:14:27.402Z'
---
> [!NOTE]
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

---
title: How do you mentor junior engineers and raise the bar of a team?
topic: behavioral
kind: concept
difficulty: easy
tags: [leadership, mentoring, code-review, star, team-growth, feedback, onboarding]
order: 40
spokenAnswer: >-
  For me mentoring starts with understanding the person. In the first one to one I ask what they want to get better at
  and where they feel stuck, and I look at their recent work to see the gaps myself. Then I give them stretch work with a
  safety net instead of a stream of easy tickets. A concrete example is a junior engineer on my team who was struggling
  with concurrency bugs in our async order processing. Instead of fixing her PRs for her, we paired on a real incident
  where a shared HashMap was being written from several consumer threads. I let her drive and asked questions. Afterwards
  she wrote a short internal guide on how our thread pools and Kafka consumers are configured, and she presented it to the
  team. Three months later she owned that module and was reviewing other people's concurrency changes. In code review I
  explain the why, label comments as must fix or nit, and switch to a call when a thread gets long. At team level I raise
  the bar with lightweight habits: short design docs for big changes, a definition of done that includes metrics and
  alerts, on-call shadowing and blameless postmortems. I measure success by how much the team needs me less over time.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Mentoring is a **core senior responsibility**: your impact is measured by the team's output, not just yours. A strong answer covers two levels:

- **Individual**: understand goals and gaps, give stretch work with support, teach through real problems, give specific feedback, and gradually hand over ownership.
- **Team**: raise the bar through repeatable practices — code review culture, design docs, definition of done, on-call and postmortems — so quality doesn't depend on you being in the room.

Back it with **one concrete story** that has a measurable outcome (they own a module, lead a feature, got promoted).

## What the interviewer is evaluating

| Signal | Example of evidence |
|---|---|
| Multiplier mindset | You talk about team outcomes, not only your own code |
| Adaptability | You adjust style to the person (teach vs coach vs sponsor) |
| Patience and empathy | You let people struggle productively instead of taking over |
| Feedback skills | Specific, timely, kind, actionable |
| Systems thinking | You build practices that scale beyond 1:1 help |
| Outcomes | Promotions, ownership, fewer incidents, faster onboarding |

## A mental model: teach → coach → delegate → sponsor

```mermaid
stateDiagram-v2
    [*] --> Teach: new to the area
    Teach --> Coach: understands basics
    Coach --> Delegate: can deliver with light review
    Delegate --> Sponsor: owns it reliably
    Sponsor --> [*]: leads and mentors others
    note right of Teach
        Explain, pair, show examples
    end note
    note right of Coach
        Ask questions, let them drive
    end note
    note right of Sponsor
        Put their name forward, visible work
    end note
```

The same person can be at different stages in different areas: someone might be at "delegate" for REST APIs and "teach" for Kafka consumer semantics.

## Concrete individual practices

| Practice | How I do it |
|---|---|
| First 1:1 | Goals for the next 6–12 months, what energises them, how they like to get feedback |
| Stretch assignments | Slightly beyond current level, with an explicit check-in plan and a safety net |
| Pairing | They drive, I navigate; I ask "what do you expect to happen?" before running things |
| Code review | Explain *why*, link to docs/ADRs, label severity, approve with suggestions where safe |
| Debugging with them | Teach the method — hypotheses, evidence, thread dumps, metrics — not just the answer |
| Visible work | Let them present a design or write the postmortem; credit them publicly |
| Regular feedback | Short, specific, close to the event; praise in public, correct in private |

### Code review comments that teach

```text
must: This HashMap is written from the Kafka listener threads (concurrency = 3 in
      KafkaConsumerConfig), so concurrent puts can corrupt it. ConcurrentHashMap
      or keeping state per partition would fix it. Happy to pair on this.

consider: Extracting this into a record would make the intent clearer. Not blocking.

nit: naming — `processData` → `reserveInventory`?

question: What happens here if the payment provider times out after 2s?
          (Genuinely curious whether we retry or fail the order.)
```

Labelled comments reduce anxiety for juniors — they know what actually blocks the merge — and questions teach them to think through failure modes on their own.

### Teaching through a real bug

The concurrency bug from my story, reduced to its essence:

```java
@Component
class ReservationListener {

    // BUG: plain HashMap mutated from multiple consumer threads
    private final Map<String, Integer> pendingBySku = new HashMap<>();

    @KafkaListener(topics = "orders.placed", concurrency = "3")
    void onOrderPlaced(OrderPlaced event) {
        event.lines().forEach(l -> pendingBySku.merge(l.sku(), l.qty(), Integer::sum));
    }
}

// After pairing: thread-safe and atomic per key
@Component
class ReservationListenerFixed {

    private final ConcurrentHashMap<String, Integer> pendingBySku = new ConcurrentHashMap<>();

    @KafkaListener(topics = "orders.placed", concurrency = "3")
    void onOrderPlaced(OrderPlaced event) {
        // ConcurrentHashMap.merge is atomic for a single key
        event.lines().forEach(l -> pendingBySku.merge(l.sku(), l.qty(), Integer::sum));
    }
}
```

The point in the session wasn't the one-line fix; it was teaching her how to find it: reading the listener container config, taking a thread dump, writing a test that ran the listener with several threads and asserted totals.

## Raising the bar at team level

| Practice | Why it scales |
|---|---|
| Design docs for changes over ~1 week | Teaches trade-off thinking; reviews happen before code |
| ADRs | New joiners learn *why* things are the way they are |
| Definition of done incl. metrics, alerts, runbook | Ownership doesn't stop at merge |
| On-call shadowing then reverse-shadowing | Safe path into production responsibility |
| Blameless postmortems | Learning without fear; systemic fixes |
| Onboarding checklist + "first PR in week one" | Faster ramp-up, measurable |
| Rotating tech talks / reading groups | Spreads knowledge, gives juniors a stage |
| Repo instruction files and golden examples | Encodes standards for humans and AI tools alike |

## Full worked example answer (STAR)

**Situation.** "On my last team, we had two engineers who'd joined straight from university. One of them was strong at feature work but kept getting concurrency bugs in our asynchronous order processing — two production incidents in her first quarter were traced to her changes, and she was losing confidence."

**Task.** "I was the senior on that module, and my manager asked me to help her ramp up. My goal was for her to own the module independently, not for me to keep catching her bugs in review."

**Action.** "In our first 1:1 I asked what she found hardest. She said she didn't have a mental model for how our Kafka consumers used threads. So instead of more review comments, I did three things. First, we paired on the next related incident, with her driving: reading the container config, taking a thread dump, and writing a multi-threaded test that reproduced the bug. Second, I asked her to write a two-page guide on our consumer threading and retry setup, which I reviewed, and she presented it at our tech talk. Third, I gave her a stretch task — adding a dead-letter topic with retries — and agreed on check-ins every two days. In review, I switched from writing fixes to asking questions like 'what happens if this runs on two threads?'"

**Result.** "Within three months she owned the module and was the main reviewer for concurrency changes. We had no further incidents from that area for the next two quarters, and her guide became part of onboarding. She was promoted about a year later. Personally, I learned to delay giving answers — asking one more question is usually more useful than one more comment."

## Variants of this question

- "Tell me about someone you helped grow." — Use the STAR story.
- "How do you onboard new engineers?" — Checklist, buddy, first PR in week one, shadowing.
- "How do you give difficult feedback?" — Specific behaviour, impact, ask for their view, agree next steps (SBI model).
- "How do you handle a mentee who isn't improving?" — Clarify expectations, find root cause (skill, will, context), involve the manager if needed.
- "How do you balance mentoring with your own delivery?" — Mentoring *is* delivery leverage; time-box it and plan it into sprints.

## Red flags

- "I'm not really into mentoring; I prefer coding" for a senior role.
- Taking over and fixing their work yourself.
- Generic answers with no person, no story and no outcome.
- Taking credit for the mentee's achievements.
- Mentoring only as code-review nitpicking.
- Describing juniors condescendingly.

## Common follow-ups

- **How do you know mentoring is working?** Fewer review rounds over time, they take on bigger scope, they start mentoring others, less reliance on you for decisions.
- **What if someone doesn't want mentoring?** Respect it; offer help on specific problems, give good review feedback, and let the relationship develop.
- **How do you mentor someone more senior in some area than you?** Make it mutual: you learn their area, they learn yours. Mentoring isn't a hierarchy.
- **How do you mentor remotely?** Scheduled pairing, recorded walkthroughs, written design docs, and more explicit check-ins.

## Pitfalls

- Giving answers too quickly so the mentee never builds the skill.
- Only giving negative feedback; reinforce what's going well too.
- Stretch work without a safety net — that's sink-or-swim, not mentoring.
- Practices that depend on you (you are the only reviewer, only one who knows on-call).
- Measuring by hours spent rather than by growth and ownership.

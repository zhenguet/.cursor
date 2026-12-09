---
name: research
description: Investigate a technical, product, API, or repository question using high-trust primary sources. Use when the user asks for research, documentation facts, version behavior, or a source-backed comparison.
---

# Research

## Objective

Answer the research question with evidence from sources that own the facts. Prefer an accurate bounded answer over a broad collection of loosely related links.

## Workflow

When the runtime supports isolated subagents and the question benefits from independent source collection, use a fresh-context research subagent for a bounded portion of the work. Otherwise complete the research in the current context. Do not assume that a background agent exists or promise asynchronous completion.

1. **Frame the question.** Extract the decision or uncertainty, target product/repository, relevant version, date range, and requested deliverable. Keep the research scope aligned with the user request.
2. **Identify primary sources first.** Prefer official documentation, specifications, standards, release notes, source code, official API references, first-party datasets, and maintainer statements. Use secondary articles or community discussions only to discover leads or add clearly labelled practical context.
3. **Verify version and time.** For changing facts, verify the latest applicable version and publication/update date. Distinguish the date an event or change happened from the date a source reported it. Do not apply current documentation to an older version without checking compatibility.
4. **Trace material claims.** Each important claim must point to the exact source that supports it. Open the source rather than relying on search snippets. If sources disagree, compare their dates, scope, versions, and authority; explain the conflict instead of silently choosing one.
5. **Separate evidence from interpretation.** Label direct facts, deductions, assumptions, and unknowns. Do not present an inference as a documented fact.
6. **Answer the decision.** Summarize the findings, explain implications for the stated use case, and state the limitations that could change the conclusion.
7. **Preserve findings when useful.** When the user asks for a research artifact, save one Markdown report in the repository's established documentation location. If none exists, use `docs/research/<topic>.md`. Do not create multiple overlapping notes or commit the report automatically.

## Evidence table

For substantial research, use:

| Claim / question | Primary source | Version / date | Evidence and limitation |
|---|---|---|---|
| ... | URL or repository path | ... | ... |

Cite sources next to the claims they support. Keep quotations short; paraphrase the rest.

## Guardrails

- Do not delegate to an assumed background agent or promise asynchronous completion. Complete the research with the tools available in the current session.
- Do not invent sources, URLs, version numbers, benchmarks, or compatibility claims.
- Do not expose credentials or copy secret values into notes.
- Do not treat marketing claims or benchmark headlines as independent evidence.
- If primary evidence is unavailable, say so and lower confidence explicitly.
- For current or niche facts, use up-to-date source retrieval; for repository facts, inspect the actual checked-out version.

## Report

1. Research question and scope.
2. Findings with inline source citations.
3. Comparison or recommendation only when requested.
4. Unknowns, source gaps, and confidence.
5. Artifact path when a report file was requested and created.

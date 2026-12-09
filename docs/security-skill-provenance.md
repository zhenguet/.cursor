# Security Skill Provenance

The workspace includes curated security skills derived from public repositories. They are conditionally routed and do not replace `.cursor/AGENTS.md`, `prompts/security-baseline.md`, or explicit product/security requirements.

**Important attribution:** `mukul975/Anthropic-Cybersecurity-Skills` is a community-maintained repository whose name references Anthropic; it is not the official `anthropics/skills` repository. Do not imply that its skills were authored, reviewed, or endorsed by Anthropic.

## Current upstream sources

| Local skill | Upstream source | Upstream commit | License | Local status |
|---|---|---|---|---|
| `trailofbits-sharp-edges` | [Trail of Bits sharp-edges](https://github.com/trailofbits/skills/tree/main/plugins/sharp-edges/skills/sharp-edges) | `149d7b21f4067765b82e67029730b42d228ef4b4` | CC BY-SA 4.0 | Upstream body synced; local skill name and provenance frontmatter retained; references unchanged |
| `trailofbits-variant-analysis` | [Trail of Bits variant-analysis](https://github.com/trailofbits/skills/tree/main/plugins/variant-analysis/skills/variant-analysis) | `149d7b21f4067765b82e67029730b42d228ef4b4` | CC BY-SA 4.0 | Upstream body synced; local skill name and provenance frontmatter retained; references/resources unchanged |
| `anthropic-devsecops-security-scanning` | [Community Anthropic-Cybersecurity-Skills DevSecOps](https://github.com/mukul975/Anthropic-Cybersecurity-Skills/tree/main/skills/implementing-devsecops-security-scanning) | `54a798831d2266a3ca61ce68a7acb80b81160d57` | Apache-2.0 | Upstream skill, LICENSE, API reference, and agent script synced; local name/provenance retained |
| `anthropic-malicious-npm-package-triage` | [Community Anthropic-Cybersecurity-Skills npm triage](https://github.com/mukul975/Anthropic-Cybersecurity-Skills/tree/main/skills/detecting-malicious-npm-packages) | `54a798831d2266a3ca61ce68a7acb80b81160d57` | Apache-2.0 | Upstream skill body synced; supporting files were already aligned |
| `anthropic-opa-policy-as-code` | [Community Anthropic-Cybersecurity-Skills OPA](https://github.com/mukul975/Anthropic-Cybersecurity-Skills/tree/main/skills/implementing-policy-as-code-with-open-policy-agent) | `54a798831d2266a3ca61ce68a7acb80b81160d57` | Apache-2.0 | Upstream skill, LICENSE, template, references, and scripts synced; local name/provenance retained |

The previously missing DevSecOps and OPA source paths are present at the pinned upstream commit. Their required supporting files have now been restored locally; the older “upstream path no longer present” note is obsolete.

## Adaptation policy

- These files are **adaptations**, not unmodified upstream copies, because their local names and provenance frontmatter differ from source.
- Trail of Bits source is licensed CC BY-SA 4.0; preserve that license family and attribution in derivatives.
- The community Anthropic-Cybersecurity-Skills source is licensed Apache-2.0; retain the license and attribution.
- Preserve source URLs, pinned commit identifiers, license metadata, and the fact that files were modified.
- Do not imply endorsement by Trail of Bits or Anthropic.
- Import complete supporting dependencies when the upstream skill requires references, scripts, or templates. If a dependency is intentionally omitted or adapted, document the reason here.

## Maintenance rules

- Keep local adaptations subordinate to `.cursor/AGENTS.md` and `prompts/security-baseline.md`.
- Keep security routing in `prompts/skill-routing.md` and the domain workflows rather than embedding workspace policy into imported content.
- Re-check upstream source, license, and pinned commit before future syncs.
- See `docs/skill-upstream-lock.json` for all upstream repository commit pins and per-skill sync status.

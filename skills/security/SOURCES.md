# Sources

All text is written fresh for this plugin. Concepts and numbers come from the sources below; nothing is copied from CC-BY-SA material.

| Source | License | Used for |
| --- | --- | --- |
| getsentry/skills `secret-serialization` (https://github.com/getsentry/skills) | Apache-2.0 | Holder-and-sink model of secret leaks through generated serialization (repr, asdict, model_dump, JSON.stringify), the table of which exclusion mechanism blocks which path, the test idea of serializing with the sink's own serializer |
| getsentry/skills `security-review` | Apache-2.0 (its reference material derives from OWASP cheat sheets, CC-BY-SA, not reused) | Calibration: report only high-confidence findings with an attacker-controlled input, server-set config is not attacker input, framework defaults are not findings |
| getsentry/skills `gha-security-review` | Apache-2.0 | Which CI triggers an outsider controls, expression injection, the five elements of a credible workflow finding (concepts only) |
| openai/skills `security-threat-model`, `security-best-practices` (https://github.com/openai/skills) | Apache-2.0 per skill | Threat-model workflow shape: boundaries, assets, attacker capabilities, abuse paths, likelihood and impact, explicit assumptions, secure-by-default building |
| Legacy suite, `35cc01c:skills/swe-essential-skills-software-security/` (this repository's history) | This repository (own work) | Model and tool boundary rules: authority from trusted context, validate the normalized operation, read-only fetches that leak through arguments, approval bound to the real parameters |
| OWASP Top 10 (2021), ASVS 5.0, Cheat Sheet Series: SSRF Prevention, Password Storage, Session Management, File Upload, Deserialization, Logging | CC-BY-SA 4.0 | Concepts only, restated: password hashing parameters (Argon2id 19 MiB / 2 / 1, scrypt N=2^17, bcrypt cost 10+, PBKDF2 600,000), token entropy, blocked address ranges, upload and path handling, generic errors |
| OWASP Top 10 for LLM Applications (2025) | CC-BY-SA 4.0 | Concepts only: prompt injection, excessive agency, sensitive information disclosure, improper output handling |
| Trail of Bits `agentic-actions-auditor`, `sharp-edges` (https://github.com/trailofbits/skills) | CC-BY-SA 4.0 | Concepts only: AI agents in CI workflows as an injection path, unsafe-by-default API shapes |
| Simon Willison, "The lethal trifecta for AI agents" (2025) | Blog post | The three-leg framing (private data, untrusted content, exfiltration channel); restated |
| Adam Shostack, *Threat Modeling: Designing for Security* | Book | The four questions and STRIDE as prompts, restated |
| Veracode, 2025 GenAI Code Security Report | Report | Motivation only: about 45 percent of AI-generated samples failed security tests, flat across model generations |

Numbers that change over time (hashing parameters, cloud metadata addresses) are written from the OWASP cheat sheets as remembered and were not re-fetched when this was written. Recheck the Password Storage and SSRF Prevention cheat sheets before relying on them.

## Evidence this skill is measured against

Behavior cases `evals-shell/security-behavior-5` to `-12` run exploit-style hidden checks. See the report for per-arm results. An earlier `security` skill was removed because it tied the no-skill baseline on review-style cases; this one covers building and threat modelling, and diff review stays with the built-in `/security-review`.

## Upstream check 2026-12-05

Heads inspected are listed in `docs/research-heads.json` under `inspected_2026_12_05`. Permalinks are at the inspected revision. "Unchanged" means the file blob matches the revision recorded on 2026-10-22.

- getsentry/skills (Apache-2.0): [skills/secret-serialization/SKILL.md](https://github.com/getsentry/skills/blob/a582c51ee29d0f35e6ac321340796f77d43da733/skills/secret-serialization/SKILL.md), [skills/security-review/SKILL.md](https://github.com/getsentry/skills/blob/a582c51ee29d0f35e6ac321340796f77d43da733/skills/security-review/SKILL.md), [skills/gha-security-review/SKILL.md](https://github.com/getsentry/skills/blob/a582c51ee29d0f35e6ac321340796f77d43da733/skills/gha-security-review/SKILL.md): no recorded revision to compare; change since last inspection unverified.
- openai/skills (Apache-2.0, per-skill `LICENSE.txt` verified; no repository-level license): [skills/.curated/security-threat-model/SKILL.md](https://github.com/openai/skills/blob/49f948faa9258a0c61caceaf225e179651397431/skills/.curated/security-threat-model/SKILL.md) and [skills/.curated/security-best-practices/SKILL.md](https://github.com/openai/skills/blob/49f948faa9258a0c61caceaf225e179651397431/skills/.curated/security-best-practices/SKILL.md): unchanged since last inspection (repository head is the recorded revision 49f948f).
- trailofbits/skills (CC-BY-SA-4.0, concepts only): [plugins/agentic-actions-auditor/skills/agentic-actions-auditor/SKILL.md](https://github.com/trailofbits/skills/blob/149d7b21f4067765b82e67029730b42d228ef4b4/plugins/agentic-actions-auditor/skills/agentic-actions-auditor/SKILL.md) and [plugins/sharp-edges/skills/sharp-edges/SKILL.md](https://github.com/trailofbits/skills/blob/149d7b21f4067765b82e67029730b42d228ef4b4/plugins/sharp-edges/skills/sharp-edges/SKILL.md): unchanged since last inspection.
- docs/REFERENCES.md also lists cloudflare/security-audit-skill (MIT) for `security`: [skills/security-audit/SKILL.md](https://github.com/cloudflare/security-audit-skill/blob/c1c8a8c1471069fb0e188eeaff69b8e8db6564a8/skills/security-audit/SKILL.md): unchanged since last inspection (head c1c8a8c is the recorded revision).
- OWASP, Willison, Shostack, Veracode, legacy suite: not a repository; no check.

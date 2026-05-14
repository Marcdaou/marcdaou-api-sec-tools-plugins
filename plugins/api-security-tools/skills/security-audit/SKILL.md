---
name: security-audit
description: Perform a full security analysis of the application by orchestrating five specialized parallel subagents — OWASP Top 10, dependency/supply-chain, secret scanning, authentication/authorization, and infrastructure/config. Use this skill whenever the user asks for a "security audit", "security review", "security analysis", "pentest", "vulnerability scan", "OWASP check", "find security issues", "secret scan", "supply chain audit", or otherwise wants to assess the security posture of the codebase, even if they don't explicitly say "audit". Also use it before shipping to production, after large refactors that touched auth/data layers, or when a security concern is raised about specific routes, edge functions, dependencies, or config files.
---

# Security Audit

This skill runs a full security analysis of the project by dispatching five specialist subagents in parallel, then synthesizing their findings into a single prioritized report.

## When to run this

The user wants a security review of the codebase or a subsystem. They may phrase it many ways — "audit my app", "is this secure?", "check for OWASP issues", "scan for leaked secrets", "review auth before launch". In all of those cases, run the full workflow below unless the user explicitly scopes it (e.g. "just the OWASP pass").

## How it works

Five specialists, each looking at the codebase through a different lens:

1. **OWASP Top 10 auditor** — Walks the OWASP Top 10 (2021) categories against the application code.
2. **Dependency / supply-chain auditor** — Audits package manifests, lockfiles, pinning, and known-vulnerable versions.
3. **Secret scanner** — Hunts for credentials, tokens, API keys, and private keys in tracked and untracked files.
4. **Auth / authz reviewer** — Reviews authentication flows, session/token handling, and authorization checks (including row-level access).
5. **Infrastructure / config reviewer** — Reviews CI/CD, hosting config, environment variables, CORS, headers, and deployment surface.

Each runs as an independent `general-purpose` subagent so they can search the codebase in parallel without polluting your main context with raw greps and file dumps.

## Workflow

### Step 1 — Scope confirmation (one short message)

Before spawning agents, confirm scope in one line. Examples of what to clarify only if genuinely unclear:

- Which subtree to audit if the repo has multiple apps (e.g. `supabase/` only vs. also `web/`).
- Whether to include `.env*` files in the secret scan if they are present (they may legitimately contain dev-only values).
- Whether the user wants the full five-agent sweep or a single specialist.

If the user already gave a clear scope ("audit everything", "do a full security audit"), skip the question and proceed.

### Step 2 — Dispatch all five specialists in parallel

In a **single message**, spawn all five subagents with the `Agent` tool using `subagent_type: "general-purpose"`. Each agent's prompt should be the *full contents* of the matching file in `agents/` in this skill folder, with one extra line at the top telling the agent which directory to audit (the repo root unless the user scoped it down).

The five prompts to load and pass:

- `agents/owasp-auditor.md`
- `agents/dependency-auditor.md`
- `agents/secret-scanner.md`
- `agents/auth-authz-reviewer.md`
- `agents/infra-config-reviewer.md`

Read each file with the `Read` tool, then pass its contents as the agent's `prompt`. Run them in parallel — they do not depend on each other and parallelism is what makes the audit fast.

Each agent is instructed to return a structured findings list. Do not ask agents to write files; the synthesis step below produces the single artifact.

### Step 3 — Synthesize into one report

Once all five have returned, merge their findings into a single report. Deduplicate overlapping findings (e.g. OWASP "A02 Cryptographic Failures" and the secret scanner may both flag a hardcoded key — collapse to one entry, cross-referenced).

Write the report to `security-audit-report.md` at the repo root using this exact structure:

```markdown
# Security Audit Report

_Date: <YYYY-MM-DD>_
_Scope: <what was audited>_

## Executive summary

<3-5 sentences. Overall posture, count of findings by severity, top 1-2 things to fix first.>

## Findings

For each finding:

### [<SEVERITY>] <Short title>
- **Category:** <OWASP / Dependency / Secret / Auth / Infra>
- **Location:** `path/to/file.ts:42` (or "multiple — see evidence")
- **Evidence:** <Concrete excerpt or specific observation. No hand-waving.>
- **Impact:** <What an attacker could do.>
- **Recommendation:** <Concrete fix. Code snippet if short.>

## What was checked but looked OK

<Bulleted list of areas reviewed where no issues were found. This tells the reader the scope of confidence.>

## Out of scope / not checked

<Anything the agents skipped or couldn't access — e.g. runtime behavior, live infra, third-party SaaS configs.>
```

Severity levels (use these four, in order): **CRITICAL**, **HIGH**, **MEDIUM**, **LOW**. Order findings by severity, then by category. If there are zero findings in a severity tier, omit that tier rather than writing "none".

### Step 4 — Surface the top items in chat

After writing the file, post a short summary in chat: total finding counts by severity, the single most urgent item, and the path to the full report. Do not paste the whole report into chat — the user will open the file.

## Notes on running the specialists

- **Use parallel `Agent` calls in a single message.** Sequential dispatch wastes wall time; these are independent.
- **Do not run the audit yourself in the main thread.** The point of subagents is to keep raw search output (which is large and noisy) out of your context. If you find yourself grepping the repo from the main thread "to help", you're defeating the purpose.
- **Trust but verify.** Subagents summarize what they intended to do, not always what they did. Before writing a finding into the report, glance at the cited file/line to confirm it actually says what the agent claims. If a citation looks wrong, drop or correct the finding rather than propagating it.
- **No false positives in the report.** If an agent flags something that turns out to be benign on inspection (e.g. a "secret" that's actually a public publishable key, or a "missing CSRF" on a stateless API), don't include it. The report's signal-to-noise ratio is the whole point.

## Repo-specific context

This project is a Supabase backend (edge functions under `supabase/functions/`, SQL migrations under `supabase/migrations/`, tests under `supabase/tests/`) with a `web/` frontend. Things that are particularly worth looking at on this codebase:

- API-key authentication logic in `supabase/functions/_shared/auth.ts`.
- Error-shaping helpers in `supabase/functions/_shared/errors.ts` (info leakage risk).
- RLS policies in `supabase/migrations/`.
- Any `.env`, `.mcp.json`, or similar config files at the repo root — historically a source of committed secrets here.

The OWASP and infra agents should be told about this layout in their per-run preamble.

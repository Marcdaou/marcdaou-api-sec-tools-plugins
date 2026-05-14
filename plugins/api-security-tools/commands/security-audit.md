---
description: Run a full security audit — OWASP, deps, secrets, auth, and infra/config in parallel
argument-hint: [optional scope, e.g. "just OWASP" or "focus on edge functions"]
---

Invoke the `security-audit` skill to dispatch the five specialist subagents in parallel and synthesize the findings into a single prioritized report.

Scope (optional): $ARGUMENTS

If no scope is provided, run the full workflow as defined in the skill. If a scope is provided, restrict the audit to the relevant subagents only.

# marcdaou-api-sec-tools

A Claude Code plugin marketplace.

## Plugins

### api-security-tools

API testing companion and parallel-subagent security audit, originally built against a Supabase Edge Functions backend.

- `/api-test` — health, auth, smoke, and regression checks
- `/security-audit` — OWASP, dependency, secret, auth, and infra/config review in parallel
- Skills: `api-test-companion`, `security-audit`

## Install

In any project, add the marketplace and install the plugin:

```
/plugin marketplace add Marcdaou/marcdaou-api-sec-tools-plugins
/plugin install api-security-tools@marcdaou-api-sec-tools
```

Or pin it durably in `.claude/settings.json`:

```json
{
  "extraKnownMarketplaces": {
    "marcdaou-api-sec-tools": {
      "source": {
        "source": "github",
        "repo": "Marcdaou/marcdaou-api-sec-tools-plugins"
      }
    }
  },
  "enabledPlugins": {
    "api-security-tools@marcdaou-api-sec-tools": true
  }
}
```

## Update

```
/plugin update api-security-tools@marcdaou-api-sec-tools
```

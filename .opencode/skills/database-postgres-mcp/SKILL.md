---
name: database-postgres-mcp
description: >-
  Installs the MCP-explorer-for-Postgress MCP server from
  github.com/BrunoMartino/MCP-explorer-for-Postgress: reads the repository,
  follows its install instructions, asks the user for the database connection
  string and exposed query port, and registers the server in the project .opencode/opencode.jsonc.
  Use when the user asks to install or configure the Postgres explorer MCP.
disable-model-invocation: true
---

# Database Postgres MCP

Installs and configures the Postgres explorer MCP server for the current project.

## Step 1 — Get the repository

```bash
git clone https://github.com/BrunoMartino/MCP-explorer-for-Postgress.git
```

Clone into a tools location outside the project source (e.g. `~/.local/share/mcp/` or a directory the user prefers — ask if unclear).

If the clone fails (404/auth): the repo may be private. Ask the user for access (SSH remote, token) or the corrected URL. **Do not substitute a different Postgres MCP without explicit approval.**

## Step 2 — Read before installing

Read the repo's `README.md` (and any `INSTALL`/`docs/`) and follow **its** instructions — they are the source of truth for runtime (Node/Python), dependency install command, entrypoint, and required environment variables. Typical patterns:

- Node: `npm install` (check new lockfiles with [`owasp-audit`](../controspia/owasp-audit/SKILL.md), section A06 — Vulnerable Components) and an entry like `node dist/index.js` or `npx`.
- Python: `uv sync` / `pip install -e .` and a module entrypoint.

Identify from the README: the exact env var names for the connection string and the port exposed for queries.

## Step 3 — Ask the user

Single AskQuestion / prompt covering:

1. **Connection string** — `postgresql://user:password@host:5432/dbname` (or its parts).
2. **Exposed port** for querying, if the server binds one beyond stdio.
3. Read-only credentials available? Recommend a read-only role for exploration MCPs.

## Step 4 — Register in `.opencode/opencode.jsonc`

Merge into the project config `.opencode/opencode.jsonc` (if the project keeps its OpenCode config in a root `opencode.json` / `opencode.jsonc` instead, use that file), under `mcp.servers` — do not clobber existing servers or the other keys (`instructions`, ...):

```jsonc
{
  "mcp": {
    "servers": {
      "postgres-explorer": {
        "type": "local",
        "command": ["<entrypoint from README>", "<args from README>"],
        "environment": {
          "<CONNECTION_STRING_VAR>": "{env:<CONNECTION_STRING_VAR>}",
          "<PORT_VAR>": "<port provided by user>"
        }
      }
    }
  }
}
```

`command` is an array (executable first, then its arguments); there is no `args` key.

The connection string is a **secret**, and `.opencode/opencode.jsonc` is versioned with the kit: never write the value into it. Reference it with OpenCode's `{env:NAME}` substitution, as above, and tell the user to export that variable in the environment that starts OpenCode (shell syntax such as `$NAME` is not expanded inside the config). Never write it to `.env` (only `.env.example` placeholders, per project rules).

## Step 5 — Verify & report

Ask the user to run `opencode mcp list` to confirm the server is listed and connected, then call a cheap tool (e.g. list tables/schemas) to confirm connectivity. Report: repo location, install steps executed, server name registered, env vars set (names only, never the values), verification result.

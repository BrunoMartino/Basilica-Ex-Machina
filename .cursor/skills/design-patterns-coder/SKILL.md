---
name: design-patterns-coder
description: Enforces GoF design patterns exactly as documented by the developer (docs MCP server, source gof-design-patterns; fallback GitHub repo). Use when writing or refactoring code with design patterns, during green-phase implementations (fase{n}.md / fase{n}Task.md), or when the user mentions GoF, design patterns, Strategy, Facade, Builder, Factory, Observer, etc.
---

# Design Patterns Coder

Ensures that all code using GoF patterns follows the documentation written by the developer — never any other source.

## Source of truth (mandatory order)

1. **Docs MCP server first**: look for a docs MCP server under any of these names — `docs-mcp`, `mcp-docs`, `library-mcp` (Cursor shows MCP servers with a `user-` prefix, e.g. `user-docs-mcp`) — and use the first one available. On it, run `search_docs` with `source_id: gof-design-patterns` for the pattern you need; use `get_chunk` to read the pattern's README and the example in the target language.
2. **Single fallback**: only if none of those servers exists, or the source/chunks are not ingested, read the repository `https://github.com/BrunoMartino/design-patterns-exemples-GoF.git` (the pattern's README + the example in the target language).
3. **Forbidden**: patterns from any other origin — existing code, the internet or the model's memory.

## Implementation rules

- Use only languages and patterns present in the documentation; if the language has no example or the pattern is not in the docs, do not use it.
- Patterns that cause a subclass explosion (Template Method, Chain of Responsibility, Bridge, etc.) are forbidden, unless the user explicitly asks for them.
- Composition over inheritance; inheritance only when composing is not possible.
- If the language allows simplified function-based versions (e.g. a Strategy function in TypeScript), prefer that path.
- Prioritize classes/objects that can be reused by the features already listed or by future features.
- The code must follow the same format, writing and organization as the example read (or as close as possible); `docs/harness/code_conventions.md` takes priority over the example's style.

## Validation

If the solution requires a language or pattern that is missing from the documentation, stop and validate the next steps with the user before implementing.

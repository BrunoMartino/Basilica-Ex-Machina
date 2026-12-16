---
name: babylon-gardens
description: >-
  Sets up the machine-level static-analysis toolchain and Lefthook, and runs the
  deterministic check-only Quality Run for Go, Python, TypeScript/JavaScript, PHP and C#
  (format, static analysis, security, dead code, cyclomatic/cognitive complexity,
  duplication, tests) with a failures-only SARIF/JSON report. Use when bootstrapping
  the gate, installing lefthook, gitleaks, semgrep, jscpd, ruff, mypy, bandit, vulture,
  radon, complexipy, staticcheck, gosec, gocyclo, gocognit, deadcode, biome, knip,
  oxlint, eslint-plugin-sonarjs, php-cs-fixer, phpstan, phan or phpmd, or the .NET SDK checks
  (dotnet format, analyzers on dotnet build, vulnerable packages), or when running / reviewing the gate.
  Used by the `ingegnere` agent. SETUP installs to PATH (never project deps); RUN is
  scripts/check.sh — check-only, never fixes, never installs.
---

# Babylon Gardens

Two modes. Never add these CLIs to `pyproject.toml` / `package.json` / `go.mod` / `composer.json` / `*.csproj`.

| Mode | When | What |
|------|------|------|
| **SETUP** | User asked to set up the gate, or `ingegnere` step "Toolchain" (after user approval) | Install missing CLIs on the user PATH; write thin repo configs, `scripts/quality/*` and `lefthook.yml`; `lefthook install` **only** with `--git-hooks` |
| **RUN** | Agent audit / repair loop, "run the gate", end of a wave | `scripts/check.sh` — `lefthook validate` + `scripts/quality/run.sh`. Check-only |

## Non-negotiables

- **RUN never runs `lefthook install` and never fixes** (no `--fix`, `--write`, `format` without check). RUN never installs anything: a missing CLI or a missing `lefthook.yml` / `scripts/quality/*` → stop and point to SETUP.
- **Human commit/push only goes through Lefthook after SETUP `--git-hooks`.** Git hooks are installed by SETUP and nothing else.
- **Agents always go through `check.sh`.** Agents never call `lefthook run`, never rely on git hooks to validate their work, and never commit with `--no-verify`.
- Install on the machine PATH, never as project dependencies. Never install language runtimes (Go, Python via uv, Node, PHP, the .NET SDK); a missing runtime is reported and that stack is skipped. The cross-language tools are the exception to "skipped": Semgrep is installed with `uv` and jscpd with `npm` on every stack, so SETUP (`--plan` included) fails up front when `uv` or Node/npm is missing and that tool is not already on PATH.
- Coverage and test runners stay in the project env (pytest, go test, the JS test script, PHPUnit/Pest, `dotnet test`). SETUP does not install them.

## SETUP

Run from the **target repo** root:

```bash
.opencode/skills/babylon-gardens/scripts/setup.sh --plan        # print the install plan, change nothing
.opencode/skills/babylon-gardens/scripts/setup.sh               # apply
.opencode/skills/babylon-gardens/scripts/setup.sh --git-hooks   # apply + lefthook install
```

| Flag | Effect |
|------|--------|
| `--plan` | Dry run: lists CLIs to install and files to write. Show it to the user and wait for approval |
| `--git-hooks` | `lefthook install` (pre-commit + pre-push in this repo). Only when the user wants git hooks |
| `--force` | Overwrite existing gate configs/scripts (default: skip files that exist). Never overwrites an existing `quality-baseline.json` |
| `--dir PATH` | Target another directory |

Env: `QUALITY_GATE_BIN_DIR` (default `~/.local/bin`), `QUALITY_GATE_TOOLS_DIR` (default `~/.local/share/quality-gate`, isolated composer projects for the PHP tools). Linux/macOS; on Windows run it from WSL or Git Bash.

Versions are pinned at the top of `setup.sh`. Release binaries (Lefthook, Gitleaks, jq, Biome) are checked against their SHA-256 in `scripts/checksums.sha256` before install; a missing entry or a mismatch fails the install (bumping one of those versions means adding its hashes there). npm installs keep npm's audit on. A CLI already on PATH is kept: `=` when it reports the pinned version, `~` with a warning when it does not (SETUP never reinstalls it; the Go tools are read with `go version -m`); every installed CLI is smoke-tested (`--version`; `deadcode -h` and `gocyclo` / `gocognit` on an empty directory, since those three have no `--version`) and a CLI that does not run is reported as an error. `--plan` creates nothing, the bin directory included; the "add it to PATH" warning is checked against the PATH SETUP was started with.

### Stack detection → CLIs

Always: Lefthook, Gitleaks, jq (release binaries), Semgrep (`uv tool`), jscpd (`npm -g`).

| Stage | Go (`go install`) | Python (`uv tool`) | JS/TS | PHP (isolated composer) | C# (.NET SDK, nothing installed) ³ |
|-------|-------------------|--------------------|-------|-------------------------|-----------------------------------|
| Format | `gofmt` (toolchain) | Ruff (`ruff format`) | Biome (`biome format`) | PHP-CS-Fixer | `dotnet format --verify-no-changes` |
| Static analysis | staticcheck | mypy + `ruff check` | Biome (`biome lint`) | PHPStan, Phan ¹ | `dotnet build -warnaserror` (compiler + the analyzers the project enables) |
| Security | gosec | Bandit | Biome `security` group | — | `dotnet list package --vulnerable --include-transitive` |
| Dead code | `deadcode` (x/tools) + staticcheck `U1000` | Vulture | Knip (`npm -g`) | PHPMD `unusedcode` + PHPStan `*.unused` | build rules `IDE0051`, `IDE0052`, `IDE0060` (`IDE0005` when the project reports it) |
| Cyclomatic complexity | gocyclo | Radon (`radon cc`) | Oxlint `eslint/complexity` ² | PHPMD `CyclomaticComplexity` | build rule `CA1502` |
| Cognitive complexity | gocognit | complexipy | Oxlint + `eslint-plugin-sonarjs` (`sonarjs/cognitive-complexity`) ² | PHPStan + `tomasvotruba/cognitive-complexity` | **not covered** (`S3776` only when the project references `SonarAnalyzer.CSharp`) |

Cross-language: Gitleaks (secrets), Semgrep (security), jscpd (duplication).

¹ Phan 6 runs on PHP ≥ 8.1; SETUP falls back to Phan 5 (pinned `PHAN5_VERSION`) on PHP 8.0. Without the `ast` extension, `run.sh` passes `--allow-polyfill-parser`. The analysed PHP version is inferred from `composer.json` (`require.php`).

² Oxlint owns JS/TS complexity and runs **together with Biome**: Biome keeps format, lint and security; Oxlint runs only the two complexity rules (every other category is off in `.oxlintrc.json`). Oxlint and `eslint-plugin-sonarjs` live in one isolated npm project under `QUALITY_GATE_TOOLS_DIR/js/oxlint`; the `oxlint` on PATH is a wrapper that sets `NODE_PATH` so the `sonarjs` JS plugin resolves. An `oxlint` already on PATH is kept and must resolve `eslint-plugin-sonarjs` itself, otherwise the complexity stage reports a `tool-error`.

³ C# runs on the .NET SDK alone; SETUP installs nothing for it and only checks that `dotnet` is on PATH. Every command runs once per target: the repo's own `*.sln` / `*.slnx` files, or its `*.csproj` files when there is no solution. C# sources without any of them cannot be analysed and fail every .NET-served stage.

- **Static, dead code, cyclomatic complexity** come from one `dotnet build <target> --no-incremental -warnaserror` (a failed build with no parsed diagnostic is a `tool-error`). Its diagnostics are routed per rule: `IDE0005` / `IDE0051` / `IDE0052` / `IDE0060` → `deadcode`, `CA1502` / `S3776` → `complexity`, everything else → `static`. The gate enables `IDE0051`, `IDE0052`, `IDE0060` and `CA1502` itself, with `cyclomatic_max` as the `CA1502` threshold, through `scripts/quality/dotnet/` (`quality-gate.props` → `quality-gate.globalconfig` + `CodeMetricsConfig.txt`), passed only to this build as `-p:CustomAfterMicrosoftCommonProps` together with `-p:EnforceCodeStyleInBuild=true`; the repo's own builds never load it. An entry for the same rule in the repo's `.editorconfig` / `.globalconfig` wins over the gate's (.NET precedence), so setting one of them to `none` there hides findings (`babylon-gate`).
- **Not covered for C#** (stated here, never a silent pass elsewhere): cognitive complexity — the .NET SDK has no such rule; `S3776` is reported only when the project itself references `SonarAnalyzer.CSharp`, with Sonar's own threshold, not `cognitive_max`. `IDE0005` (unused `using`) — it only runs on build when the project generates its XML documentation file, so the gate does not force it. Semgrep and Gitleaks cover C# like every other language.
- **Format** is the whole `dotnet format` (whitespace, code style and analyzer fixes at the project's `.editorconfig` severities); the pre-commit job only fixes whitespace (`dotnet format whitespace --folder`).
- **Security**: `dotnet restore` + `dotnet list package --vulnerable --format json` (JSON output needs SDK 7.0.200 or later; it needs the network, like Semgrep's registry rulesets).

Signals: `go.mod` / `*.go`; `pyproject.toml` / `uv.lock` / `*.py`; `package.json` / `*.ts|tsx|js|jsx|mjs|cjs`; `composer.json` / `*.php`; `*.sln` / `*.slnx` / `*.csproj` / `*.cs` (anywhere in the repo's own files, `bin/` and `obj/` excluded). Manifests count at the repo root; source files count only when they belong to the repo: not git-ignored, and not under `.claude/`, `.cursor/`, `.opencode/` (the kit ships its own `.php`/`.go`/`.py`/`.js` files), `node_modules/`, `vendor/`, `.venv/`, `venv/`, `dist/`, `build/`, `coverage/`, `graphify-out/` or `.quality/`. A stack that is not detected gets no CLI and no config, and `run.sh` applies the same rule. Biome is a standalone binary and Oxlint an isolated npm project (no `devDependency`); ESLint/Prettier are not used.

### Repo files (skipped if present unless `--force`)

| File | Purpose |
|------|---------|
| `lefthook.yml` | Git lifecycle (see below) |
| `scripts/quality/run.sh`, `scripts/quality/aggregate.sh` | The Quality Run and its jq aggregator |
| `quality-baseline.json` | Thresholds, Semgrep rulesets, test commands. Never overwritten once it exists, `--force` included |
| `.gitleaks.toml` | Shared by pre-commit and the Quality Run |
| `.jscpd.json` | Duplication scope |
| `ruff.toml`, `mypy.ini` | Python (skipped when `pyproject.toml` has `[tool.ruff]` / `[tool.mypy]`) |
| `biome.json` | JS/TS format + lint + security |
| `.oxlintrc.json` | JS/TS cyclomatic + cognitive complexity (skipped when `.oxlintrc.jsonc` / `oxlint.config.ts` exists: the Quality Run then uses that file, which must carry the `eslint/complexity` and `sonarjs/cognitive-complexity` rules of the template) |
| `.php-cs-fixer.dist.php`, `phpstan.neon`, `.phan/config.php`, `phpmd.xml` | PHP (PHP paths: `src/`, `app/`, `lib/` when present, else `.`). `.php-cs-fixer.dist.php` is skipped when `.php-cs-fixer.php` exists: the Quality Run and the pre-commit job then use that file |
| `scripts/quality/dotnet/quality-gate.props`, `quality-gate.globalconfig`, `CodeMetricsConfig.txt` | C# rules and `CA1502` threshold, loaded only by the Quality Run's `dotnet build` ³ |
| `.gitignore` | Adds `.quality/` |

`quality-baseline.json` (harness wins — copy thresholds from `docs/harness/*` when they exist):

```json
{
  "cyclomatic_max": 10,
  "cognitive_max": 15,
  "duplication_max_percent": 3,
  "security_fail_severity": "medium",
  "semgrep_configs": ["p/default"],
  "test_commands": {}
}
```

`test_commands` overrides the defaults per stack (`go`, `python`, `js`, `php`, `csharp`), e.g. `{"python": "uv run pytest -q tests/unit"}`; the C# default is `dotnet test <target>` for each target. `.oxlintrc.json`, `phpstan.neon`, `phpmd.xml` and `scripts/quality/dotnet/CodeMetricsConfig.txt` get the thresholds written in at SETUP; when a threshold changes, update the baseline and re-run SETUP with `--force` (or edit those files) so tool configs stay in parity. `--force` rewrites the scripts and the tool configs from the baseline and never the baseline itself: an existing `quality-baseline.json` is always kept.

`security_fail_severity` is the lowest security severity that fails (`low`, `medium` — the default — or `high`; any other value stops `run.sh` with exit 2). Raising it weakens the gate (`babylon-gate`).

| Value | Semgrep (rule severity) | gosec (`-severity`) | Bandit (`--severity-level`) | `dotnet list package --vulnerable` |
|-------|-------------------------|---------------------|-----------------------------|------------------------------------|
| `low` | every finding | `low` | `low` | Low and above |
| `medium` | WARNING / MEDIUM and above | `medium` | `medium` | Moderate and above |
| `high` | ERROR / HIGH / CRITICAL | `high` | `high` | High, Critical |

Semgrep is not filtered with its `--severity` flag (it only knows INFO / WARNING / ERROR and drops rules rated LOW / MEDIUM / HIGH / CRITICAL); `aggregate.sh` filters on the SARIF level of each rule. Not thresholded by this key: Gitleaks (any finding fails) and Biome's `security` group — its rules carry a diagnostic level, not a security severity, so every error or warning of the group fails whatever the value.

### Generated `lefthook.yml`

```yaml
pre-commit:           # parallel; each job scoped by glob to {staged_files}, kit folders excluded
  - gitleaks git --pre-commit --staged --redact --no-banner --config .gitleaks.toml
  - gofmt -w / ruff format / biome format --write / php-cs-fixer fix / dotnet format whitespace --folder   (stage_fixed: true)
pre-push:
  - scripts/quality/run.sh --stage all
```

The pre-commit formatters are the only place anything is auto-fixed, and only for human commits after `--git-hooks`. The agent's RUN stays check-only.

## RUN

```bash
.opencode/skills/babylon-gardens/scripts/check.sh                                  # all stages
.opencode/skills/babylon-gardens/scripts/check.sh --stage static,deadcode          # only these stages
.opencode/skills/babylon-gardens/scripts/check.sh --stage all --path src/billing   # scope the report
```

`check.sh` checks that `lefthook`, `jq`, `lefthook.yml` and `scripts/quality/*` exist, runs `lefthook validate` (silent unless it fails), then `scripts/quality/run.sh` with the same arguments. On the console it prints one summary line (`PASS`, or `FAIL — N failure(s)` per stage); tool output never reaches the console. It never runs `lefthook install`, never runs `lefthook run`, and never fixes.

### Quality Run (`scripts/quality/run.sh`)

- Stages, in order: `format` → `static` → `security` → `deadcode` → `complexity` → `duplication` → `tests` (`all` = every stage).
- Every tool writes its machine output to `.quality/<tool>.sarif` (or `.json` / `.jsonl`; tools with text output are normalized to `.quality/<tool>.norm.jsonl`). Logs go to `.quality/<tool>.log`. `.quality/` is wiped at the start of every run.
- `--path` filters the report; the tools still scan the repository.
- One exclusion list (`EXCLUDE_DIRS` in `run.sh`), at any depth: `.git`, `.quality`, `node_modules`, `vendor`, `.venv`, `venv`, `dist`, `build`, `coverage`, `graphify-out` and the agent-kit folders `.claude`, `.cursor`, `.opencode` (the kit is not the repo's code). Stack detection and every tool follow it — through CLI flags, explicit file lists, or the config templates SETUP writes, which carry the same folders; Knip's report is filtered by it. C# file lists also leave out `bin/` and `obj/`. Exceptions: Gitleaks keeps its own, shorter allowlist in `.gitleaks.toml` (`.quality`, `node_modules`, `vendor`, `.venv`, `venv`, `graphify-out`) — a secret is a leak wherever it sits, so the kit folders and build output are still scanned for secrets; Bandit also skips `tests/`; gosec cannot exclude `dist`, `build`, `coverage` or `venv` (its flag matches by substring), so Go files there are still scanned by it. A repo that keeps its own tool config (SETUP skips the template) must list these folders there itself.
- Secrets count in the files git tracks or does not ignore: a finding in an untracked, git-ignored file (a local `.env`) is dropped from the Gitleaks report, while a committed file, or an untracked file that is not ignored, still fails. Outside a git repository the whole directory counts. The pre-commit job (`gitleaks git --pre-commit --staged`) is unchanged.
- A CLI missing from PATH is a `tool-missing` failure; a tool that exits non-zero without a usable report is a `tool-error` failure. Both count in every requested stage the tool serves (PHPStan and `dotnet build` serve `static`, `deadcode` and `complexity`). PHPStan's general errors (the `errors` array of its report: no file, no rule) are filed once, as `phpstan-error`: under `static`, or else under the first requested stage PHPStan serves (`deadcode`, then `complexity`). Every tool records its exit code in `.quality/<tool>.exit`; for the tools with text output a non-zero exit is accepted only when it is the tool's "findings" code and at least one finding was parsed (`ruff format` 1, gocyclo / gocognit 1, Vulture 3, `dotnet build` any code with a parsed diagnostic; gofmt and `deadcode` never exit non-zero for findings), otherwise it is a `tool-error`. The gate never passes silently.

### Report (`.quality/report.json`)

`aggregate.sh` merges every report with jq and keeps **failures only** (SARIF `error`/`warning`, results above threshold, failed tests):

```json
{
  "stages": ["static", "deadcode"],
  "scope": ["src/billing"],
  "count": 2,
  "by_stage": { "static": 1, "deadcode": 1 },
  "failures": [
    { "tool": "mypy", "stage": "static", "rule": "return-value", "severity": "error",
      "file": "src/billing/invoice.py", "line": 42, "message": "Incompatible return value type ..." }
  ]
}
```

Exit code 0 only when `count` is 0. `report.json` is the only file to read: successful checks, info notes and tool logs never enter it. Open a tool's raw report or `.log` only when one failure needs more context than its `message`.

Pass rules: any Gitleaks finding fails (in a file git tracks or does not ignore); Semgrep, gosec and Bandit findings and vulnerable NuGet packages at or above `security_fail_severity` (default `medium`) fail; every error or warning of Biome's `security` group fails; complexity above `cyclomatic_max` / `cognitive_max` per function or method fails; total duplication above `duplication_max_percent` fails (every clone is then listed).

## Do not

- Do not silence findings (inline disables, ignore files, baselines, raised thresholds) without the user's approval.
- Do not edit `scripts/quality/*` to skip a stage or a tool; fix the code or ask the user.
- No extra Cursor/Claude hook and no extra Lefthook skill.

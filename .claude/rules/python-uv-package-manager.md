---
description: uv is the Python package and environment manager (Python targets only)
paths:
  - "**/*.py"
  - "**/pyproject.toml"
  - "**/uv.lock"
  - "**/requirements*.txt"
---

# Python Uses UV

Applies only when the target has Python of its own (`pyproject.toml`, `uv.lock`, `requirements*.txt` or `*.py` outside the kit folders `.claude/`, `.cursor/`, `.opencode/`). In a repo without Python this rule is inert: it never justifies adding Python, `uv` or Python tooling to it.

In a Python target, always use `uv` for Python package and environment management.

## Required

- Use `uv add` to install dependencies.
- Use `uv remove` to uninstall dependencies.
- Use `uv sync` to install from lock/config state.
- Use `uv run` to execute Python tools and scripts.
- Use `uv venv` for virtual environment creation when needed.

## Do Not Use

- Do not use `pip install` directly.
- Do not use `python -m pip ...`.
- Do not use `pipenv`, `poetry`, or `conda` in this repository.

## Examples

```bash
# ✅ Correct
uv add fastapi pydantic
uv remove requests
uv sync
uv run pytest
uv run python main.py

# ❌ Incorrect
pip install fastapi
python -m pip install pydantic
poetry add fastapi
```

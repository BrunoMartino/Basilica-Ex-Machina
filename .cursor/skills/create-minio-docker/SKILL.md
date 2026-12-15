---
name: create-minio-docker
description: Generates a MinIO installation (Dockerfile + docker-compose.yml) and an install.md with step-by-step Coolify deployment instructions, including access methods (API/Console), bucket creation via mc or Console, and the credentials/env vars applications need. Use when the user asks to install MinIO, set up S3-compatible object storage in Docker, or deploy MinIO on Coolify.
disable-model-invocation: true
---

# Create MinIO Docker

Generates a single-node MinIO installation (Dockerfile + docker-compose) ready to deploy on Coolify, with an `install.md` documenting deploy, access, bucket creation and credentials.

## Information to collect before generating

Ask the user (or infer from context) only what is missing:

1. **Target directory** — default: `minio/` at the project root.
2. **Coolify domains** — one for the S3 API (port 9000, e.g. `s3.example.com`) and one for the Console (port 9001, e.g. `minio.example.com`).
3. **Initial buckets** — names, and whether any needs anonymous download access (public assets).

## Files to generate

Use the templates in [templates.md](templates.md) **verbatim**, replacing only the `<...>` placeholders:

| File | Content |
|------|---------|
| `<target>/Dockerfile` | `quay.io/minio/minio` image with `server /data --console-address ":9001"` |
| `<target>/docker-compose.yml` | `minio` service + one-shot `createbuckets` service (mc) that creates the buckets on the first deploy |
| `<target>/install.md` | Step-by-step Coolify deploy, access, buckets and credentials |
| `.env.example` (root) | Placeholders for the variables (see the credentials section) |

## Credential rules (mandatory)

- **Never** write real `MINIO_ROOT_USER` / `MINIO_ROOT_PASSWORD` values in versioned files or in `.env`. Only placeholders in `.env.example`; real values go in Coolify's Environment Variables.
- In `install.md`, instruct the user to generate a strong password (`openssl rand -hex 16`) and to create a **dedicated access key** (Console → Access Keys, or `mc admin accesskey`) for the applications — apps do **not** use the root credentials.
- Variables the applications consume (document them in the consuming project's `.env.example`):

```bash
S3_ENDPOINT=https://s3.example.com
S3_ACCESS_KEY=changeme
S3_SECRET_KEY=changeme
S3_BUCKET=mybucket
S3_REGION=us-east-1
S3_FORCE_PATH_STYLE=true
```

## Coolify specifics (reflect them in the compose file and in install.md)

- Coolify uses Traefik as its proxy: do **not** publish ports with `ports:`; declare only `expose: [9000, 9001]` and map the two domains in the Coolify UI (API domain → port 9000, Console domain → port 9001).
- Set `MINIO_SERVER_URL=https://<api-domain>` and `MINIO_BROWSER_REDIRECT_URL=https://<console-domain>` — without them the Console and pre-signed URLs break behind the proxy.
- Named volume for `/data` (Coolify persists named volumes across deploys).
- Healthcheck: `mc ready local` (available in the image) or `curl -f http://localhost:9000/minio/health/live`.

## install.md structure

Follow the template in [templates.md](templates.md). Mandatory sections:

1. **Prerequisites** — Coolify installed, domains with DNS pointed.
2. **Deploy on Coolify** — create a Docker Compose resource, point it at the repo/directory, set the env vars, map the domains, deploy.
3. **Access methods** — web Console (root login), S3 API (endpoint + SDK/mc), `mc alias set` example.
4. **Bucket creation** — through the compose `createbuckets` service (automatic), through the Console and through `mc mb`; anonymous policy with `mc anonymous set download` when applicable.
5. **Credentials for the environments** — creating the dedicated access key, and the variable block for the applications' `.env.example`.

## Final verification

- `docker compose config` validates with no errors.
- No real secret in a versioned file.
- `install.md` references the same service, volume and variable names used in the compose file.

# Templates — create-minio-docker

Replace only the `<...>` placeholders. Keep the rest verbatim.

## Dockerfile

```dockerfile
FROM quay.io/minio/minio:latest

VOLUME ["/data"]
EXPOSE 9000 9001

CMD ["server", "/data", "--console-address", ":9001"]
```

## docker-compose.yml

```yaml
services:
  minio:
    build: .
    restart: unless-stopped
    expose:
      - "9000"
      - "9001"
    environment:
      MINIO_ROOT_USER: ${MINIO_ROOT_USER}
      MINIO_ROOT_PASSWORD: ${MINIO_ROOT_PASSWORD}
      MINIO_SERVER_URL: https://<api-domain>
      MINIO_BROWSER_REDIRECT_URL: https://<console-domain>
    volumes:
      - minio-data:/data
    healthcheck:
      test: ["CMD", "mc", "ready", "local"]
      interval: 10s
      timeout: 5s
      retries: 5

  createbuckets:
    image: quay.io/minio/mc:latest
    depends_on:
      minio:
        condition: service_healthy
    restart: "no"
    entrypoint: >
      /bin/sh -c "
      mc alias set local http://minio:9000 $${MINIO_ROOT_USER} $${MINIO_ROOT_PASSWORD} &&
      mc mb --ignore-existing local/<bucket-1> &&
      exit 0
      "
    environment:
      MINIO_ROOT_USER: ${MINIO_ROOT_USER}
      MINIO_ROOT_PASSWORD: ${MINIO_ROOT_PASSWORD}

volumes:
  minio-data:
```

Notes for the agent:

- One `mc mb --ignore-existing local/<bucket>` per requested bucket.
- Public download bucket: add `mc anonymous set download local/<bucket>` after the `mc mb`.
- If the user does not want their own Dockerfile, replace `build: .` with `image: quay.io/minio/minio:latest` and add `command: server /data --console-address ":9001"`.

## .env.example (addition)

```bash
# MinIO (real values only in Coolify's Environment Variables)
MINIO_ROOT_USER=changeme
MINIO_ROOT_PASSWORD=changeme
```

## install.md

```markdown
# MinIO — Deploy on Coolify

## 1. Prerequisites

- Coolify installed and reachable.
- DNS pointed at the Coolify server:
  - `<api-domain>` → S3 API
  - `<console-domain>` → web Console

## 2. Deploy on Coolify

1. **Projects → Add Resource → Docker Compose** and point it at this repository/directory (`<target>/docker-compose.yml`).
2. Under **Environment Variables**, set:
   - `MINIO_ROOT_USER` — e.g. `admin`
   - `MINIO_ROOT_PASSWORD` — generate it with `openssl rand -hex 16`
3. Under **Domains** of the `minio` service, map:
   - `https://<api-domain>` → port **9000**
   - `https://<console-domain>` → port **9001**
4. Click **Deploy**. The `createbuckets` service runs once and creates the initial buckets.

## 3. Access methods

### Web Console

- URL: `https://<console-domain>`
- Login: `MINIO_ROOT_USER` / `MINIO_ROOT_PASSWORD`

### S3 API (applications and mc)

- Endpoint: `https://<api-domain>` (path-style, region `us-east-1`)

```bash
mc alias set myminio https://<api-domain> <ACCESS_KEY> <SECRET_KEY>
mc ls myminio
```

## 4. Buckets

Created automatically on the first deploy: `<bucket-list>`.

To create more:

- **Console**: Buckets → Create Bucket.
- **mc**: `mc mb myminio/<new-bucket>`
- Public download: `mc anonymous set download myminio/<bucket>`

## 5. Credentials for the applications

Do not use the root credentials in the applications. Create a dedicated access key:

1. Console → **Access Keys → Create Access Key** (or `mc admin accesskey create myminio/`).
2. Store the generated pair in the application's secret manager / Coolify Environment Variables.

Environment variables for the consuming application's `.env.example`:

```bash
S3_ENDPOINT=https://<api-domain>
S3_ACCESS_KEY=changeme
S3_SECRET_KEY=changeme
S3_BUCKET=<bucket-1>
S3_REGION=us-east-1
S3_FORCE_PATH_STYLE=true
```
```

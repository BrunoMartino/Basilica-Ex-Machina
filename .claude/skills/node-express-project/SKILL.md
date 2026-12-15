---
name: node-express-project
description: >-
  Scaffolds a Node.js + Express + TypeScript (ESM) development environment via npm
  or bun (asks the user), with Zod validation, Prisma or Drizzle ORM (asks the
  user), response-delivery optimization (compression, clustering/worker
  threads), and Vitest for automated tests. Use when the user asks to create or
  bootstrap an Express project or API.
disable-model-invocation: true
---

# Node Express Project

Scaffolds a production-lean Express API. Do not reinvent choices the user already stated in the prompt.

## Step 1 — Ask (only what's missing)

Single AskQuestion call:

1. **Package manager**: npm or bun?
2. **ORM**: Prisma or Drizzle? (and target DB: postgres/mysql/sqlite)
3. **Parallelism**: worker threads for CPU-bound work (piscina), cluster mode for multi-core (Node `cluster` / PM2), or none for now?

## Step 2 — Install

Base (adapt `npm i` ↔ `bun add`, `npm i -D` ↔ `bun add -d`); `npm pkg set type=module` writes `"type": "module"` into `package.json`:

```bash
npm init -y
npm pkg set type=module
npm i express zod helmet cors compression
npm i -D typescript tsx vitest supertest @types/node @types/express @types/cors @types/compression @types/supertest
```

Do not run `tsc --init` — what it writes changes between TypeScript versions. Write `tsconfig.json`:

```json
{
  "compilerOptions": {
    "target": "es2023",
    "module": "nodenext",
    "rootDir": "src",
    "outDir": "dist",
    "types": ["node"],
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true
  },
  "include": ["src"]
}
```

ORM (per answer):

```bash
# Prisma
npm i @prisma/client && npm i -D prisma && npx prisma init --datasource-provider postgresql
# Drizzle
npm i drizzle-orm pg && npm i -D drizzle-kit @types/pg
```

Parallelism (per answer): `npm i piscina` (worker pool) — cluster mode needs no lib (`node:cluster`) or use PM2 in deploy.

## Step 3 — Structure

```
src/
├── app.ts            # express app: helmet, cors, compression, json, routes
├── app.test.ts       # tests sit beside the code: src/**/*.test.ts
├── server.ts         # listen (+ optional cluster bootstrap)
├── routes/
├── controllers/
├── services/
├── middlewares/validate.ts   # zod middleware
└── workers/          # piscina tasks, if chosen
```

Key files — `middlewares/validate.ts`:

```typescript
import { z, type ZodType } from "zod";
import type { Request, Response, NextFunction } from "express";

export const validate = (schema: ZodType) =>
  (req: Request, res: Response, next: NextFunction) => {
    const result = schema.safeParse({ body: req.body, query: req.query, params: req.params });
    if (!result.success) return res.status(400).json({ errors: z.flattenError(result.error) });
    next();
  };
```

`app.ts` order: `helmet()` → `cors({ origin: [...] })` → `compression()` → `express.json({ limit: "1mb" })` → routes (`GET /health` among them) → error handler. The project is ESM (`"type": "module"` + `module: nodenext`): every relative import carries the `.js` extension, in sources and tests alike (`import { app } from "./app.js"`). Update `.env.example` (never `.env`) with `PORT` and `DATABASE_URL` placeholders.

`package.json` scripts: `"dev": "tsx watch src/server.ts"`, `"build": "tsc -p tsconfig.build.json"`, `"start": "node dist/server.js"`, `"test": "vitest run"`.

Tests live under `src/` as `*.test.ts` (inside `rootDir`, so `tsc` accepts them); `tsconfig.build.json` keeps them out of `dist/`:

```json
{
  "extends": "./tsconfig.json",
  "exclude": ["src/**/*.test.ts"]
}
```

## Step 4 — Vitest

`vitest.config.ts` at the project root:

```typescript
import { defineConfig } from "vitest/config";

export default defineConfig({
  test: { environment: "node", include: ["src/**/*.test.ts"] },
});
```

Test files import `describe` / `it` / `expect` from `vitest` (no globals). Seed one passing integration test (`src/app.test.ts`, supertest against `GET /health`) and follow the [`tester`](../tester/SKILL.md) skill for feature work (Red/Green).

## Step 5 — Verify & report

Run `npm run dev` (health check responds), `npm test` and `npm run build` (it must pass and leave no `*.test.*` file under `dist/`). Report: manager/ORM chosen, packages installed, structure created, test result.

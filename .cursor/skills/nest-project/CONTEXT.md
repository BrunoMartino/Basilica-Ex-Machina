# CONTEXT.md — NestJS AI-First Architecture

Canonical spec. Nest stays Nest. Import First is about the readability of the Dependency Graph, **not** a replacement for DI.

> **Nest remains responsible for composition and lifecycle. The source code remains responsible for declaring the architecture explicitly.**

> **NestJS with Explicit Dependency Architecture.**

## 1. Goal

Make the Dependency Graph navigable in the code: no discovering providers through distant modules, scattered tokens or mental factories, and no loading the whole app to understand one feature.

## 2. Explicit Architecture, Automatic Runtime

DI stays (`constructor(private readonly repo: UserRepository)`). Dependency **discovery** must tend to zero.

```text
imports → constructor dependencies → module providers → Nest container → runtime
```

## 3. Do not modify NestJS

No fork, no container of your own, no changes to DI, module resolution, reflection, lifecycle, decorators or request scopes. Adaptation only through conventions, folders, explicit imports, local modules, lint, static analysis and a **derived** graph.

## 4–5. Import First + constructor injection

Dependencies are visible through `import` + constructor. Avoid string tokens, global modules, opaque factories, service locator, and `ModuleRef.get()` / `ModuleRef.resolve()` as normal DI.

## 6–7. Concrete Provider First; tokens are the exception

Register the class. **Do not introduce a token when the class does the job.** A token (`Symbol`) only for multiple implementations, ports/adapters, config, plugins or externals — **local** to the feature (`billing/payment.tokens.ts`), never `src/infrastructure/tokens/everything.tokens.ts`.

## 8–11. Modules, locality, globals, barrels

Module = composition boundary. A feature folder is understandable on its own. `@Global()` only with a justification. Barrels must not hide dozens of exports; prefer `from '@/users/user.service'`.

## 12–13. Dynamic modules and factories

`ConfigModule.forRoot()` is fine. Do not use `forFeature` to hide static providers. Factories are short (one composition decision), never mini-containers.

## 14–15. Composition root and direction

```text
AppModule → Feature Module → Application Service → Domain/Port → Infrastructure Adapter
```

Forbidden: Repository → Controller, Infrastructure → Feature Controller.

## 16–18. Feature-first

`src/<feature>/` + `app.module.ts` as the root. **Forbidden**: `src/controllers|services|repositories|entities|modules` as the primary layout.

Simple feature: flat files in the folder. A complex feature **may** have `application/`, `domain/`, `infrastructure/`, `presentation/` — do not force the split. That is **not** global DDD/Clean.

`exports` = public API. Do not reach into another feature's internals.

## 19–20. No service locator / hidden resolution

`moduleRef.get`, `container.resolve`, `registry.get` are a justified exception, not the normal path.

## 21–25. Derived graph + progressive disclosure

Source of truth: the code. IR: `graphify-out/graph.json` + `GRAPH_REPORT.md` (the equivalent of `architecture.graph.json`). Do not keep a hand-written `ARCHITECTURE.md` that duplicates the code.

Context by levels: graph → feature folder → direct deps → implementation. Dense format (dependency tree, exports, external deps). No narrative.

## 26–28. Imports are metadata; decorators stay

Nest decorators (`@Module`, `@Injectable`, `@Controller`, guards, interceptors) stay. Forbidden: `@AutoInjectEverything()` / `@Feature({ database, cache, messaging })` that hides providers.

## 29–31. Shared, infra, ports

Specialized modules (`DatabaseModule`, `CacheModule`), not a god-object `CommonModule`. Infra is encapsulated. Interfaces only at real boundaries — no `IUserService` / `IWhatever` for ceremony.

## 32–34. Tests and DI

Unit: `new UserService(mockRepo)`. Integration: `Test.createTestingModule({ imports: [UsersModule] })`. E2E: the Nest app. Do **not** replace DI with `new Service()` in the application. TestingModule is never abandoned.

## 35. Provider checklist

Injectable? Dependency visible in the constructor? In the feature's module? Export needed? Token needed? Direct import possible? Can an agent find the origin in 1–2 files? If not → simplify.

## 36. Metrics (target)

| Metric | Target |
|--------|--------|
| Dependency Discovery Depth | ≈ 1–2 files |
| Hidden / Global / Dynamic Resolution Rate | ≈ 0% (except justified infra) |
| Feature Context Size | small and predictable |

## 37–38. AI-Friendly + golden rule

An agent locates the feature, entrypoint, deps, external deps and boundaries, and changes behavior **without** loading the app. Between two equivalent solutions, prefer the one whose graph reads from imports + constructors + `@Module`. Optimize for less inference/navigation/context and more locality — not for fewer lines.

## 39. Do not

Remove DI; build a parallel container; add magic decorators for AI; use `new` everywhere; eliminate Modules/decorators; duplicate the graph by hand; write architecture docs that diverge from the code.

## 40–41. Target

Nest runtime (DI, lifecycle, modules, HTTP) + explicit architecture (imports, constructors, local modules) + static graph (Graphify) + progressive context = **AI-First NestJS**.

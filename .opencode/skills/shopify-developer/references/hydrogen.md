# Hydrogen Reference

Hydrogen is Shopify's headless toolkit. Starting with version **2026-10** (generally available October 14, 2026) it is a **framework-agnostic JavaScript library** that you add to the framework you already use, not a framework of its own. Your app owns the server entry, the router and the build; Hydrogen supplies the Shopify-specific parts: a Storefront API client, request handlers for the routes Shopify owns, cart and customer-account handlers, and client-side stores.

Hydrogen versions **2026-04 and earlier** (a framework built on Remix, later React Router) are now called **legacy Hydrogen**. Existing legacy storefronts keep working; see [Migrating from legacy Hydrogen](#migrating-from-legacy-hydrogen).

## Overview

| Item | Value |
|------|-------|
| Package | `@shopify/hydrogen` (2026.10.x) |
| Model | Library added to your framework; no Hydrogen CLI dev server, no Hydrogen Vite plugin for builds |
| Frameworks | Any JavaScript framework that runs server code. Starters: React Router (Oxygen) and Next.js (Vercel Shop). Bindings: React and Vue; other frameworks use the core directly |
| APIs | Storefront API `2026-10` and Customer Account API `2026-10` (pinned by Hydrogen 2026-10) |
| Hosting | Anywhere your framework runs, including Shopify Oxygen |
| Node.js | 22.12 or later, or 24 |
| Docs | <https://shopify.dev/docs/storefronts/hydrogen> · API reference <https://shopify.dev/docs/api/hydrogen/latest> |

### Package entry points

| Entry point | Contains |
|-------------|----------|
| `@shopify/hydrogen` | Core: Storefront API client, `gql`, request handlers, route templates, cart / product / collection / predictive-search stores, money formatting, analytics, Shop Pay, caching |
| `@shopify/hydrogen/react` | React bindings: `createCartComponents()`, `createProductComponents()`, `ShopifyScripts`, `ShopPayButton` |
| `@shopify/hydrogen/vue` | Vue bindings: the same components, with composables in place of hooks |
| `@shopify/hydrogen/customer-account` | Customer Account API client, its own `gql`, customer session helpers |
| `@shopify/hydrogen/vite` | Vite plugins for local development (trusted local HTTPS) |
| `@shopify/hydrogen/ts-plugin` | TypeScript plugin that validates and types `gql()` queries in the editor |

## Getting Started

Two paths; both use the same package.

```bash
# 1. Add Hydrogen to a project of your own
npx create-react-router@latest my-store
cd my-store
npx @shopify/hydrogen@latest setup

# 2. Or deploy a starter template:
#    - React Router template → Oxygen, from the Shopify admin
#    - Next.js → clone Vercel Shop (https://github.com/vercel/shop)
```

Running `setup` interactively in an empty folder offers to create a storefront from the Hydrogen template.

Hydrogen ships agent skills inside the package (20 at general availability). After upgrading Hydrogen, refresh them with `npx @shopify/hydrogen skills sync`.

Hydrogen does not ship a component library: you build the storefront UI yourself. The framework must run server code, because Hydrogen handles requests before your router does.

### Environment variables

```bash
# .env
PUBLIC_STORE_DOMAIN=your-store.myshopify.com
PUBLIC_STOREFRONT_ID=<your storefront ID>
PRIVATE_STOREFRONT_API_TOKEN=<your private Storefront API token>
PUBLIC_CHECKOUT_DOMAIN=<your checkout domain>
# PUBLIC_STOREFRONT_API_TOKEN=   # leave commented out unless you use a public token

# Customer accounts
SHOP_ID=<your numeric shop ID>
PUBLIC_CUSTOMER_ACCOUNT_API_CLIENT_ID=<your Customer Account API client ID>
SESSION_SECRET=<a random string of 32 or more characters>
```

For a project linked to a Hydrogen storefront, `npx shopify hydrogen env pull` writes these values. On Oxygen the storefront's environment provides them. Tokens come from the Hydrogen channel (Oxygen) or the Headless channel (other hosts).

## Storefront API Client

Create the client on the server, once per request, and query it with `gql` documents.

```ts
import {
  createShopifyRequestContext,
  createStorefrontClient,
  gql,
} from '@shopify/hydrogen';

const {PUBLIC_STORE_DOMAIN, PRIVATE_STOREFRONT_API_TOKEN} = process.env;
// Oxygen sets this header. Other hosts use their own trusted header.
const buyerIp = request.headers.get('oxygen-buyer-ip');

const requestContext = createShopifyRequestContext({
  request,
  i18n: {language: 'EN', country: 'US'},
  buyerIp,
});

const storefront = createStorefrontClient({
  type: 'private',
  requestContext,
  config: {
    storeDomain: PUBLIC_STORE_DOMAIN,
    privateStorefrontToken: PRIVATE_STOREFRONT_API_TOKEN,
  },
});

const {data} = await storefront.graphql(
  gql(`
    query Home {
      products(first: 3) {
        nodes { handle title }
      }
    }
  `),
);
```

### Client types

| `type` | Token | Use it for |
|--------|-------|------------|
| `"public"` | Public token, or no token (tokenless) | Browser-safe reads, mock.shop, the default scaffold before you have tokens |
| `"private"` | Private token, with a trusted buyer IP | Server-rendered requests on behalf of a customer: cart, personalized pages |
| `"private_no_buyer_context"` | Private token, without a buyer IP | Catalog reads that are the same for everyone: prerendering, static generation, sitemaps, webhooks |

Private tokens are server-only; `createStorefrontClient()` throws if a private client is created in the browser. Hydrogen does not guess which header holds the buyer IP: read it from a header your hosting provider sets and customers cannot spoof. The client fills declared `$country` and `$language` variables from the request context's `i18n`.

### Cache strategies

Pass a caching strategy per query. The client needs a `cache` store (and `waitUntil`) in its `config`.

```ts
import {Cache} from '@shopify/hydrogen';

const {data} = await storefront.graphql(COLLECTION_QUERY, {
  variables: {handle},
  cache: Cache.long(),
});
```

| Strategy | `maxAge` | `staleWhileRevalidate` | Use it for |
|----------|----------|------------------------|------------|
| `Cache.long()` | 1 hour | 23 hours | Data that rarely changes: collections, pages, menus |
| `Cache.short()` | 1 second | 9 seconds | Data that changes often but can be briefly stale |
| `Cache.none()` | None | None | Explicitly opting a query out of caching |

`Cache.long()` and `Cache.short()` accept overrides, like `Cache.short({maxAge: 60})`; `Cache()` defines a custom strategy with `maxAge`, `staleWhileRevalidate` and `staleIfError`. For data that does not come from the Storefront API client, use `createRunWithCache()` or `createFetchWithCache()`.

## Request Handling

Hydrogen's request handlers run around your framework's router:

1. Create a request context from the request, the buyer's IP address and your market settings.
2. Create a Storefront API client from the request context.
3. Run `handleShopifyRoutes()`, which answers the routes Hydrogen owns (like `/api/cart` and `/checkout`) before your router runs.
4. Pass the client to your loaders.
5. If your router returns a 404, run `handleShopifyRedirects()`, which checks the store's URL redirects.

```ts
import {
  createShopifyRequestContext,
  createStorefrontClient,
  handleShopifyRedirects,
  handleShopifyRoutes,
} from '@shopify/hydrogen';
import {appRouter} from './app-router';
import {cartHandlers} from './cart-handlers';
import {routeTemplates} from './route-templates';
import {createSessionManager} from './session';

export async function handleRequest(
  request: Request,
  env: {PUBLIC_STORE_DOMAIN: string},
) {
  const requestContext = createShopifyRequestContext({
    request,
    i18n: {language: 'EN', country: 'US'},
  });
  const storefront = createStorefrontClient({
    type: 'public',
    requestContext,
    config: {storeDomain: env.PUBLIC_STORE_DOMAIN},
  });
  const sessionManager = await createSessionManager(request);

  // Shopify routes, like /api/cart and checkout, run before your router
  const shopifyRoute = handleShopifyRoutes({
    request,
    requestContext,
    storefrontClient: storefront,
    sessionManager,
    routeTemplates,
    handlers: [cartHandlers],
  });
  if (shopifyRoute) return shopifyRoute;

  // Your router renders pages, and its loaders query the Storefront API
  const routedResponse = await appRouter(request, {storefront});

  // Store URL redirects run only when your router doesn't match
  if (routedResponse.status === 404) {
    const redirect = await handleShopifyRedirects({
      request,
      storefrontClient: storefront,
      routeTemplates,
    });
    if (redirect) return redirect;
  }

  const response = new Response(routedResponse.body, routedResponse);
  requestContext.applyResponseHeaders(response.headers);
  return response;
}
```

Details that fail silently when missed:

- `handleShopifyRoutes()` decides synchronously whether it owns a request and returns a promise of a response or `null`: check the result without awaiting it.
- Reuse the request context from the Storefront API client; creating a second one makes `handleShopifyRoutes()` throw.
- Without `requestContext.applyResponseHeaders()`, Shopify's response headers are missing from your pages.
- Without `routeTemplates`, `?variant=` links on custom product paths do not redirect.

### Route templates

```ts
// app/lib/route-templates.ts
import {defineShopifyRouteTemplates} from '@shopify/hydrogen';

export const routeTemplates = defineShopifyRouteTemplates({
  productInCollection: '/products/:productHandle',
});
```

### React Router: loaders

In a React Router app the wiring lives in a root middleware (`future.v8_middleware: true` in `react-router.config.ts`) that sets the client on a typed React Router context. Loaders read it from there:

```tsx
// app/routes/products.$handle.tsx
import {storefrontClientContext} from '~/lib/storefront';

export async function loader({context, params}: Route.LoaderArgs) {
  const storefront = context.get(storefrontClientContext);
  const {data} = await storefront.graphql(PRODUCT_QUERY, {
    variables: {handle: params.handle},
  });
  // ...
}
```

Routing, data loading and rendering belong to your framework. In React Router 7, return a plain object where legacy code used `json()`, and an object that contains promises where it used `defer()`.

## Cart

The cart is a server handler plus a client-side store.

```ts
// app/lib/cart-handlers.ts
import {createCartServerHandlers} from '@shopify/hydrogen';

export const cartHandlers = createCartServerHandlers();
```

```ts
// app/lib/cart.ts
import {createCartComponents} from '@shopify/hydrogen/react';

import type {cartHandlers} from '~/lib/cart-handlers';

export const {CartProvider, useCart, useCartForm} =
  createCartComponents<typeof cartHandlers>();
```

```tsx
import {useCart} from '~/lib/cart';

export function CartCount() {
  const count = useCart((cart) => cart.data.totalQuantity);
  return <span>{count}</span>;
}
```

- `createCartServerHandlers()` serves `/api/cart`: it reads the cart ID from a cookie, runs the cart query or mutation and returns JSON to the cart store. Register it in the `handlers` array of `handleShopifyRoutes()`.
- Cart forms post to `/api/cart` as native HTML forms, so they work before JavaScript loads. Use `useCartForm()` (spread `formProps()`, and `register()` each field and action) for line quantities, line removal, discount codes, the order note and cart attributes.
- Add to cart on a product page uses `useProductForm()` from `createProductComponents()`, rendered inside `CartProvider`.
- Render every cart surface from the store: `useCart((state) => state.data)`. Read pending state from the store (`useCart((state) => state.pending.lines)`), not from a router fetcher.
- Load the cart in the root loader with `await cartHandlers.get({storefrontClient, request})` and pass the result's `data` to `CartProvider` as `initialData`.
- Without React or Vue, use `createCartStore()` and `createCartFormRegister()` from `@shopify/hydrogen`.
- Apps and agents can change the cart through the standard storefront action `window.Shopify.actions.updateCart({lines: [...]})`, the same contract Liquid themes use.

## Customer Accounts

`createCustomerAccountClient()` comes from `@shopify/hydrogen/customer-account`, together with `createCustomerAccountServerHandlers()` and `createCustomerSession()`. Register the account handlers next to the cart handlers; they own `/account/login`, `/account/logout`, `/account/authorize` and `/account/refresh`, so do not create route files for those paths, and link to them with plain `<a>` and `<form>` elements so the request reaches the server. Customer accounts need a cookie-backed session manager, and login needs HTTPS even locally (`localHttps()` from `@shopify/hydrogen/vite`).

## Analytics, UI and SEO

- Render `ShopifyScripts` from `@shopify/hydrogen/react` in the root layout and publish every event, including page views, to the `window.Shopify.analytics` event bus. Nothing publishes events for you; track cart changes with `useCartAnalytics()`.
- Hydrogen 2026-10 does not export image, money or pagination components. Use an `<img>` element with Shopify CDN URLs (or your framework's image component), `formatMoney()` for prices, and the collection store for pagination.
- `ShopPayButton` is imported from `@shopify/hydrogen/react` or `@shopify/hydrogen/vue`.
- SEO tags come from your framework (React Router's `meta` export). Write your own sitemap queries and run them with `storefront.graphql()`.

## Typed Queries

Hydrogen includes the Storefront API and Customer Account API schemas. Wrap each query in `gql()` from `@shopify/hydrogen` (or from `@shopify/hydrogen/customer-account`), and add the editor plugin:

```json
{
  "compilerOptions": {
    "plugins": [{"name": "@shopify/hydrogen/ts-plugin"}]
  }
}
```

`hydrogen gql check` validates fields in `gql()` queries that `tsc` does not catch. Import object types from `@shopify/hydrogen/storefront-api-types` and `@shopify/hydrogen/customer-account-api-types`.

## Deployment

### Shopify Oxygen

```json
{
  "scripts": {
    "dev": "hydrogen skills check --mode=warn && vite dev",
    "build": "react-router build",
    "preview": "react-router build && vite preview",
    "deploy": "shopify hydrogen deploy --assets-dir dist/client --worker-dir dist/server",
    "typecheck": "react-router typegen && tsc && hydrogen gql check --fail-on-warn"
  }
}
```

```bash
npx shopify hydrogen link        # link the project to the storefront created in the Shopify admin
npx shopify hydrogen env pull    # pull its environment variables into .env
npx shopify hydrogen deploy --assets-dir dist/client --worker-dir dist/server
```

- Set React Router's `buildDirectory` to `dist` in `react-router.config.ts`. React Router builds to `build` by default; without this setting the build succeeds but the deploy uploads nothing.
- `--worker-dir` must contain `index.js` or `index.mjs`. Oxygen runs a single Worker bundle, so build the server without code splitting.
- The Worker entry is a module Worker at `server.ts` in the project root.
- On Oxygen the Worker gets its environment variables from the storefront's environment, not from `.env`.

### Vite configuration (React Router on Oxygen)

```ts
// vite.config.ts
import {reactRouter} from '@react-router/dev/vite';
import {localHttps} from '@shopify/hydrogen/vite';
import {oxygen} from '@shopify/mini-oxygen/vite';
import {defineConfig} from 'vite';

const enabled =
  process.env.VITE_LOCAL_HTTPS === '1' ||
  process.env.npm_lifecycle_event === 'dev:https';

export default defineConfig({
  plugins: [localHttps({enabled}), ...oxygen(), reactRouter()],
  resolve: {tsconfigPaths: true},
});
```

`oxygen()` (MiniOxygen 4.2.0 or later, Oxygen's local runtime) returns an array of plugins, so spread it. The official template also lists `ssr.optimizeDeps.include` entries that prevent CommonJS errors in MiniOxygen; copy them from the migration guide or the template.

### Other hosts

Hydrogen's core depends only on `fetch` and other web platform APIs, so the storefront deploys wherever the framework runs (for example Next.js on Vercel). Supply the tokens from the Headless channel and read the buyer IP from the host's trusted header.

## Migrating from legacy Hydrogen

Applies to storefronts on `@shopify/hydrogen` 2026.4.x or earlier, on Remix or React Router. Moving from Remix to React Router 7 and moving off legacy Hydrogen are separate migrations; a storefront still listing `@remix-run/*` packages needs both. `shopify hydrogen upgrade` only upgrades within legacy Hydrogen. The package ships a `migrate-to-hydrogen-2026-10` agent skill.

Versions the 2026-10 migration guide was tested with: `react-router` and `@react-router/dev` 7.15.1 (pin every React Router package to the same version), `react` / `react-dom` `^19.2.7`, `vite` `^8.0.3`, `@shopify/cli` 4.8.1, `@shopify/mini-oxygen` 4.2.2. Remove `@shopify/cli-hydrogen`, `@shopify/remix-oxygen` and `react-router-dom`.

| Legacy Hydrogen | Hydrogen 2026-10 |
|-----------------|------------------|
| `createHydrogenContext` in `server.ts`, `hydrogenRoutes`, `hydrogenPreset`, `@shopify/hydrogen/oxygen` | A root middleware that creates the client and runs the request handlers |
| `query` on `context.storefront` | `storefrontClient.graphql()` from a typed React Router context |
| `context.cart`, `createCartHandler` and a `/cart` action route | `createCartServerHandlers()` at `/api/cart`, plus a client-side cart store |
| `CartForm`, `OptimisticInput`, `useOptimisticCart` | `useCartForm()` from `createCartComponents()`; `useProductForm()` from `createProductComponents()` for add to cart |
| `CacheLong`, `CacheShort`, `CacheNone`, `CacheCustom`, `createWithCache` | `Cache.long()`, `Cache.short()`, `Cache.none()`, `Cache()`, `createRunWithCache()` / `createFetchWithCache()` |
| `createCustomerAccountClient` from `@shopify/hydrogen` | The same function from `@shopify/hydrogen/customer-account`, with `createCustomerAccountServerHandlers()` and `createCustomerSession()` |
| `Analytics.Provider`, `useAnalytics`, `getShopAnalytics` | `ShopifyScripts` and the `window.Shopify.analytics` event bus |
| `Image`, `MediaFile`, `Money`, `useMoney`, `Pagination`, `getPaginationVariables` | Your own components, `formatMoney()`, the collection store |
| `VariantSelector`, `useOptimisticVariant`, `getProductOptions` | The product form store |
| `Seo`, `getSeoMeta`, `getSitemap`, `getSitemapIndex` | React Router's `meta` export and your own sitemap queries |
| `storefrontRedirect` | `handleShopifyRedirects()` |
| `Video`, `ExternalVideo`, `ModelViewer`, `RichText`, `Script`, `parseMetafield`, `parseGid` | Your own code; no replacement |
| `createContentSecurityPolicy`, `NonceProvider`, `useNonce` | Your own CSP code; pass the nonce to `ShopifyScripts` |
| `hydrogen()` Vite plugin (still exported, throws when called) | `localHttps()` from `@shopify/hydrogen/vite` and `oxygen()` from `@shopify/mini-oxygen/vite` |
| `shopify hydrogen dev` / `shopify hydrogen build` | `vite dev` / `react-router build` |
| `json()` and `defer()` (Remix) | A plain object; an object that contains promises |

Still exported from `@shopify/hydrogen`: `AnalyticsEvent`, `createStorefrontClient()` (new options), `flattenConnection()`, `getSelectedProductOptions()`, `formatMoney()`, the `MoneyV2` type.

Full steps: <https://shopify.dev/docs/storefronts/hydrogen/migrate>.

## Best Practices

1. **Create the Storefront API client once per request** and reuse its request context
2. **Use a `"private"` client with a trusted buyer IP** for cart and personalized requests; `"private_no_buyer_context"` for shared catalog reads
3. **Cache catalog queries** with `Cache.long()` / `Cache.short()`; never cache customer-specific data under a shared key
4. **Request only the fields you need** - results are typed from the selection
5. **Let `handleShopifyRoutes()` own Shopify routes** - do not create route files for `/api/cart`, `/checkout` or the account login paths
6. **Render cart UI from the cart store**, not from loader data
7. **Publish analytics events yourself** - page views, product views, cart views and cart changes
8. **Pin React Router packages to one version** tested with your Hydrogen release
9. **Run `npm run typecheck`** (`hydrogen gql check`) before deploying
10. **Preview the built Worker** (`npm run preview`) and request data-backed pages before deploying to Oxygen

## Sources (verified 2026-12)

- <https://shopify.dev/changelog/hydrogen-2026-10-is-now-available> — GA announcement (October 14, 2026), `setup`, skills, starters
- <https://shopify.dev/docs/storefronts/hydrogen> — library model, package entry points, stores
- <https://shopify.dev/docs/api/hydrogen/latest> — client, request handling, cart examples, API version pin
- <https://shopify.dev/docs/storefronts/hydrogen/migrate> — legacy mapping, tested versions, scripts, Vite and React Router config
- <https://shopify.dev/docs/storefronts/hydrogen/data-fetching> and `/data-fetching/caching` — client types, cache strategies
- <https://shopify.dev/docs/storefronts/hydrogen/deploy/oxygen> — Worker entry, build output, link / env pull / deploy
- <https://shopify.dev/docs/storefronts/hydrogen/getting-started> — template versus existing project

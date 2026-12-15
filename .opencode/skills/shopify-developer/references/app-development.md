# App Development Reference

Guidance for building Shopify apps with Shopify CLI 5, the React Router app template, Polaris web components, App Bridge and app extensions. Examples target API version `2026-10`.

Current stack in one table:

| Layer | Use | Legacy (do not start new work on it) |
|-------|-----|--------------------------------------|
| App template | `shopify-app-template-react-router` | Remix template (archived November 27, 2026), Node template |
| Server package | `@shopify/shopify-app-react-router` | `@shopify/shopify-app-remix` — legacy note: only for an existing Remix app that has not been upgraded yet |
| Admin UI | Polaris web components (`<s-page>`, `<s-section>`, …) from the Shopify CDN | Polaris React (`@shopify/polaris` npm package; deprecated, repository archived September 11, 2026) |
| Embedding | App Bridge from `https://cdn.shopify.com/shopifycloud/app-bridge.js`, with `@shopify/app-bridge-react` helpers | npm `createApp()` initialization |
| UI extensions | Preact + Polaris web components | React-based extension components |
| App management | Dev Dashboard (<https://dev.shopify.com/dashboard/>) and `shopify.app.toml` | — |

## Core Capabilities

### 1. Shopify CLI Setup

**Requirements:** Node.js 22.12 or higher, a Node.js package manager (npm, Yarn 1.x or pnpm), Git 2.28.0 or higher.

**Install Shopify CLI:**

```bash
# Using npm
npm install -g @shopify/cli@latest

# Using Homebrew (macOS only)
brew tap shopify/shopify
brew install shopify-cli

# Verify installation
shopify version
```

Shopify CLI is at major version 5 (5.2.x in 2026-12). Since 4.0 it upgrades itself with the package manager it was installed with, except in CI, in project-local installs, and across major versions: to move to a new major run `npm install -g @shopify/cli@5` (or `shopify upgrade`). Turn auto-upgrade off with `shopify config autoupgrade off`.

CLI 5.0 changes the JSON output contracts of several commands (for example `theme list` now returns `{"themes": [...]}` with string IDs) and removes the earlier `app logs` and `app logs sources` commands; Function logs from a dev preview appear in `app dev`. CLI 5.2.0 adds a different `shopify app logs`, which lists historical logs (`--type webhook`, `graphql`, `function`, `rest`, `ui-extension`, …) and exits. Review <https://shopify.dev/docs/api/shopify-cli/migrate/5-0> before upgrading scripts and CI.

**Create New App:**

```bash
shopify app init --template=https://github.com/Shopify/shopify-app-template-react-router
# or: shopify app init --template reactRouter

# App structure created:
my-app/
├── app/                    # React Router routes and server code
│   ├── routes/
│   │   ├── app.tsx                      # Embedded layout: auth, AppProvider, navigation
│   │   ├── app._index.tsx               # Home page
│   │   └── webhooks.app.uninstalled.tsx # Webhook handler
│   ├── shopify.server.ts   # shopifyApp() configuration
│   └── db.server.ts        # Prisma client (session storage)
├── extensions/             # App extensions
├── prisma/                 # Session storage schema (SQLite by default)
├── shopify.app.toml        # App configuration
├── package.json
└── README.md
```

`--template` accepts `reactRouter`, `none`, or any GitHub repository URL. `--template node` and `--template remix` are deprecated since CLI 5.1.0, show a warning, and will be removed in the next major release.

Apps created with Shopify CLI also appear in the Dev Dashboard, and each `shopify app deploy` adds a version there.

**App Configuration (shopify.app.toml):**

```toml
# This file stores app configuration

name = "my-app"
client_id = "your-client-id"
application_url = "https://your-app.com"
embedded = true

[access_scopes]
# API access scopes
scopes = "write_products,read_orders,read_customers"

[auth]
redirect_urls = [
  "https://your-app.com/auth/callback"
]

[webhooks]
api_version = "2026-10"

  [[webhooks.subscriptions]]
  topics = ["app/uninstalled"]
  uri = "/webhooks/app/uninstalled"

  [[webhooks.subscriptions]]
  topics = ["products/create", "products/update"]
  uri = "/webhooks/products"

  # Mandatory compliance topics for apps distributed through the Shopify App Store
  [[webhooks.subscriptions]]
  compliance_topics = ["customers/data_request", "customers/redact", "shop/redact"]
  uri = "/webhooks/compliance"

[build]
automatically_update_urls_on_dev = true
```

`uri` accepts an HTTPS URL, a relative path starting with a slash, a Google Pub/Sub URI or an Amazon EventBridge ARN. When `use_legacy_install_flow` is omitted or `false` under `[access_scopes]`, the app uses Shopify managed installation.

### 2. Development Workflow

**Start Development Server:**

```bash
# Build and preview the app on a dev store, watching for changes
shopify app dev

# While running, app dev:
# - creates a dev preview of your configuration and extensions on the chosen dev store
# - serves your self-hosted web app (React Router template) behind a reverse proxy
# - sets up external networking (tunnel, or localhost with --use-localhost)
# - serves GraphiQL for the Admin API (press g in the terminal)
```

The dev preview stays on the store after `app dev` stops. Restore the released version with `shopify app dev clean` (or the Dev Console in the Shopify admin). Reset the linked organization, app and store with `shopify app dev --reset`.

**Deploy App:**

```bash
# Create and release an app version (configuration + all extensions)
shopify app deploy

# Create a version without releasing it, then release later
shopify app deploy --no-release
shopify app release --version <version>
```

`shopify app deploy` releases configuration and extensions only. The web app itself is hosted by you (see Deployment).

**Environment Variables (.env):**

```bash
SHOPIFY_API_KEY=your_api_key
SHOPIFY_API_SECRET=your_api_secret
SCOPES=write_products,read_orders
SHOPIFY_APP_URL=https://your-app.com
DATABASE_URL=postgresql://...
```

Set these on the production host together with `NODE_ENV=production`. `shopify app env show` displays the environment variables used to deploy the app and its extensions.

### 3. App Architecture (React Router)

**app/shopify.server.ts:**

```typescript
import "@shopify/shopify-app-react-router/adapters/node";
import {
  ApiVersion,
  AppDistribution,
  shopifyApp,
} from "@shopify/shopify-app-react-router/server";
import { PrismaSessionStorage } from "@shopify/shopify-app-session-storage-prisma";
import prisma from "./db.server";

const shopify = shopifyApp({
  apiKey: process.env.SHOPIFY_API_KEY,
  apiSecretKey: process.env.SHOPIFY_API_SECRET || "",
  apiVersion: ApiVersion.October26,
  scopes: process.env.SCOPES?.split(","),
  appUrl: process.env.SHOPIFY_APP_URL || "",
  authPathPrefix: "/auth",
  sessionStorage: new PrismaSessionStorage(prisma),
  distribution: AppDistribution.AppStore,
  future: {
    expiringOfflineAccessTokens: true,
  },
});

export default shopify;
export const apiVersion = ApiVersion.October26;
export const addDocumentResponseHeaders = shopify.addDocumentResponseHeaders;
export const authenticate = shopify.authenticate;
export const unauthenticated = shopify.unauthenticated;
export const login = shopify.login;
export const registerWebhooks = shopify.registerWebhooks;
export const sessionStorage = shopify.sessionStorage;
```

The template and library handle expiring offline access tokens (required for new apps, see `api-admin.md`).

**app/routes/app.tsx (embedded layout):**

```tsx
import type { HeadersFunction, LoaderFunctionArgs } from "react-router";
import { Outlet, useLoaderData, useRouteError } from "react-router";
import { boundary } from "@shopify/shopify-app-react-router/server";
import { AppProvider } from "@shopify/shopify-app-react-router/react";

import { authenticate } from "../shopify.server";

export const loader = async ({ request }: LoaderFunctionArgs) => {
  await authenticate.admin(request);

  return { apiKey: process.env.SHOPIFY_API_KEY || "" };
};

export default function App() {
  const { apiKey } = useLoaderData<typeof loader>();

  return (
    <AppProvider apiKey={apiKey}>
      <s-app-nav>
        <s-link href="/app">Home</s-link>
        <s-link href="/app/products">Products</s-link>
      </s-app-nav>
      <Outlet />
    </AppProvider>
  );
}

// Shopify needs React Router to catch some thrown responses, so that their headers are included in the response.
export function ErrorBoundary() {
  return boundary.error(useRouteError());
}

export const headers: HeadersFunction = (headersArgs) => {
  return boundary.headers(headersArgs);
};
```

Routes embedded in the Shopify admin must be nested under this layout: name them with the `app.` prefix (`app.products.tsx`). Webhook routes must not be nested under it.

**app/routes/app.products.tsx (list page):**

```tsx
import type { LoaderFunctionArgs } from "react-router";
import { useLoaderData } from "react-router";
import { authenticate } from "../shopify.server";

export const loader = async ({ request }: LoaderFunctionArgs) => {
  const { admin } = await authenticate.admin(request);

  const response = await admin.graphql(
    `#graphql
      query Products {
        products(first: 10) {
          nodes {
            id
            title
            handle
            status
          }
        }
      }`,
  );

  const { data } = await response.json();

  return { products: data.products.nodes };
};

export default function Products() {
  const { products } = useLoaderData<typeof loader>();

  return (
    <s-page heading="Products">
      <s-section padding="none">
        <s-table>
          <s-table-header-row>
            <s-table-header listSlot="primary">Title</s-table-header>
            <s-table-header>Handle</s-table-header>
            <s-table-header listSlot="secondary">Status</s-table-header>
          </s-table-header-row>
          <s-table-body>
            {products.map((product) => (
              <s-table-row key={product.id}>
                <s-table-cell>{product.title}</s-table-cell>
                <s-table-cell>{product.handle}</s-table-cell>
                <s-table-cell>
                  <s-badge>{product.status}</s-badge>
                </s-table-cell>
              </s-table-row>
            ))}
          </s-table-body>
        </s-table>
      </s-section>
    </s-page>
  );
}
```

**app/routes/app.products.$id.tsx (edit page):**

```tsx
import type { ActionFunctionArgs, LoaderFunctionArgs } from "react-router";
import { Form, useActionData, useLoaderData } from "react-router";
import { authenticate } from "../shopify.server";

export const loader = async ({ request, params }: LoaderFunctionArgs) => {
  const { admin } = await authenticate.admin(request);

  const response = await admin.graphql(
    `#graphql
      query GetProduct($id: ID!) {
        product(id: $id) {
          id
          title
          vendor
          status
        }
      }`,
    { variables: { id: `gid://shopify/Product/${params.id}` } },
  );

  const { data } = await response.json();

  return { product: data.product };
};

export const action = async ({ request, params }: ActionFunctionArgs) => {
  const { admin } = await authenticate.admin(request);
  const formData = await request.formData();

  const response = await admin.graphql(
    `#graphql
      mutation UpdateProduct($product: ProductUpdateInput!) {
        productUpdate(product: $product) {
          product {
            id
            title
          }
          userErrors {
            field
            message
          }
        }
      }`,
    {
      variables: {
        product: {
          id: `gid://shopify/Product/${params.id}`,
          title: formData.get("title"),
          vendor: formData.get("vendor"),
        },
      },
    },
  );

  const { data } = await response.json();

  return { errors: data.productUpdate.userErrors };
};

export default function ProductDetail() {
  const { product } = useLoaderData<typeof loader>();
  const actionData = useActionData<typeof action>();

  return (
    <s-page heading="Edit product">
      {actionData?.errors?.length ? (
        <s-banner tone="critical" heading="Could not save">
          {actionData.errors[0].message}
        </s-banner>
      ) : null}
      <s-section heading="Details">
        <Form method="post">
          <s-stack direction="block" gap="base">
            <s-text-field label="Title" name="title" defaultValue={product.title}></s-text-field>
            <s-text-field label="Vendor" name="vendor" defaultValue={product.vendor}></s-text-field>
            <s-button type="submit" variant="primary">Save</s-button>
          </s-stack>
        </Form>
      </s-section>
    </s-page>
  );
}
```

In an embedded app, navigate with `Link` from `react-router` (not `<a>`), submit with React Router forms or `useSubmit`, and redirect with the `redirect` returned by `authenticate.admin`, so the session survives inside the iframe.

### 4. Polaris Web Components

Polaris web components are the UI layer for App Home. They are custom elements with the `s-` prefix, loaded from the Shopify CDN — not an npm import.

**Loading (any framework):** add these tags to the document head, in this order.

```html
<head>
  <meta name="shopify-api-key" content="%SHOPIFY_API_KEY%" />
  <script src="https://cdn.shopify.com/shopifycloud/app-bridge.js"></script>
  <script src="https://cdn.shopify.com/shopifycloud/polaris-2.js"></script>
</head>
```

**Loading (React Router template):** `AppProvider` from `@shopify/shopify-app-react-router/react` renders the App Bridge and Polaris script tags for the routes it wraps. To choose the Polaris release, set `polarisUrl` in both `AppProvider` and `shopifyApp()` and keep the two values the same (needs `@shopify/shopify-app-react-router` 2.1.0 or later). With neither set, package versions 2.1.0 to 3.x load the unversioned `polaris.js`; 4.0.0 and later load `polaris-2.js`.

```tsx
// app/routes/app.tsx
<AppProvider
  apiKey={apiKey}
  polarisUrl="https://cdn.shopify.com/shopifycloud/polaris-2.js"
>
  <Outlet />
</AppProvider>
```

```ts
// app/shopify.server.ts
const shopify = shopifyApp({
  // ...
  polarisUrl: "https://cdn.shopify.com/shopifycloud/polaris-2.js",
});
```

**CDN channels:**

| Script | Serves |
|--------|--------|
| `polaris-2.js` | Newest stable Polaris 2.x (recommended for production) |
| `polaris-2.0.js` | Polaris 2.0, frozen as released |
| `polaris-N.M-rc.js` | A release candidate; can change until promoted |
| `polaris.js` | Legacy unversioned entry point: newest stable 1.x, never serves 2.x |

Polaris 2.0 has been on the stable channels since October 22, 2026 and matches the redesigned Shopify admin. It does not reach an app automatically: `polaris.js` and `polaris-1.js` keep serving Polaris 1.1.

**TypeScript:** install `@shopify/polaris-types` matching the script you load (`^2.0.0` for `polaris-2.js`).

**Common components:**

```html
<s-page heading="Settings">
  <s-button slot="primary-action" variant="primary">Save</s-button>

  <s-banner tone="success" heading="Settings saved" dismissible>
    <s-paragraph>Your changes are live.</s-paragraph>
  </s-banner>

  <s-section heading="General settings">
    <s-stack direction="block" gap="base">
      <s-text-field label="App name" name="name" value="My App"></s-text-field>

      <s-select label="Status" name="status" value="active">
        <s-option value="active" selected>Active</s-option>
        <s-option value="draft">Draft</s-option>
      </s-select>

      <s-checkbox label="Enable notifications" name="notifications"></s-checkbox>
    </s-stack>
  </s-section>

  <s-section slot="aside" heading="Status">
    <s-badge tone="success">Active</s-badge>
  </s-section>
</s-page>
```

Tags confirmed in the reference examples: `s-page`, `s-section`, `s-stack`, `s-box`, `s-divider`, `s-table` (with `s-table-header-row`, `s-table-header`, `s-table-body`, `s-table-row`, `s-table-cell`), `s-button`, `s-link`, `s-text-field`, `s-search-field`, `s-select` (with `s-option`, `s-option-group`), `s-checkbox`, `s-badge`, `s-banner`, `s-popover`, `s-tooltip`, `s-heading`, `s-paragraph`, `s-text`, `s-unordered-list`, `s-list-item`. The reference also documents button group, menu, text area, number / money / email / URL / password / date / color fields, switch, choice list, date picker, drop zone, grid, spinner, progress, modal, avatar, icon, image and thumbnail: look up the exact tag before using one. Form fields expose `change` and `input` events and a `name` used on form submission; `<s-button type="submit">` submits the closest form. Full list: <https://shopify.dev/docs/api/app-home/latest/web-components>.

### 5. App Bridge

App Bridge connects the embedded app to the Shopify admin. The CDN script exposes a global `shopify` object; `@shopify/app-bridge-react` adds React helpers.

```tsx
import { useAppBridge } from "@shopify/app-bridge-react";

export function SaveButton() {
  const shopify = useAppBridge();

  return (
    <s-button onClick={() => shopify.toast.show("Product saved")}>
      Save
    </s-button>
  );
}
```

- `shopify.toast.show(message)` shows a toast; `await shopify.idToken()` returns a session token for calls to your backend.
- The `shopify-api-key` meta tag must come before the `app-bridge.js` script tag.
- App Bridge is not versioned with Polaris; its script URL has no version and always loads the latest release.
- For direct Admin GraphQL calls from the front end with `fetch()`, set `embedded_app_direct_api_access = true` under `[access.admin]` in `shopify.app.toml`.

### 6. App Extensions

Generate any extension with `shopify app generate extension` and pick the type.

**Admin UI extensions (actions, blocks):** Preact-based, written in TSX or JSX, rendered with Polaris web components.

**extensions/product-export/shopify.extension.toml:**

```toml
api_version = "2026-10"

[[extensions]]
type = "ui_extension"
name = "Export product"
handle = "product-export"

  [[extensions.targeting]]
  target = "admin.product-details.action.render"
  module = "./src/ProductAction.tsx"

  [[extensions.targeting]]
  target = "admin.product-details.block.render"
  module = "./src/ProductBlock.tsx"
```

**extensions/product-export/src/ProductAction.tsx:**

```tsx
import {render} from 'preact';
import {useState} from 'preact/hooks';

export default async () => {
  render(<Extension />, document.body);
};

function Extension() {
  // Contextual data passed to this extension
  const productId = shopify.data.selected?.[0]?.id;
  const [status, setStatus] = useState('');

  async function exportProduct() {
    // Relative URLs resolve against your app's app_url; Shopify adds the ID token header
    const res = await fetch('/api/export', {
      method: 'POST',
      headers: {'Content-Type': 'application/json'},
      body: JSON.stringify({productId}),
    });
    setStatus(res.ok ? 'Product exported' : 'Export failed');
  }

  return (
    <s-admin-action heading="Export product">
      <s-text>{status || `Product ID: ${productId}`}</s-text>
      <s-button slot="primary-action" onClick={exportProduct}>Export</s-button>
    </s-admin-action>
  );
}
```

A block uses the same shape with `<s-admin-block heading="...">`. The `shopify` global gives access to target APIs (`shopify.data`, `shopify.query()`, `shopify.navigation.navigate()`); declare it as a readonly global for ESLint.

**Checkout and customer account UI extensions:** API version 2025-07 is the last one that supports React-based UI components. Versions 2025-10 and later use Polaris web components with Preact:

```tsx
import "@shopify/ui-extensions/preact";
import {render} from "preact";
```

Use `@shopify/ui-extensions` (version matching the API version), not `@shopify/ui-extensions-react`. Migration guide: <https://shopify.dev/docs/apps/build/checkout/migrate-to-web-components>.

**Theme app extension:** a bundle of app blocks, app embed blocks, assets and snippets. Its `shopify.extension.toml` is minimal (`type` is always `theme`); behaviour comes from each block's schema.

**extensions/product-reviews/blocks/reviews.liquid:**

```liquid
{% schema %}
{
  "name": "Product Reviews",
  "target": "content",
  "settings": [
    {
      "type": "text",
      "id": "heading",
      "label": "Heading",
      "default": "Customer Reviews"
    },
    {
      "type": "range",
      "id": "reviews_to_show",
      "label": "Reviews to Show",
      "min": 1,
      "max": 10,
      "default": 5
    }
  ]
}
{% endschema %}

<div class="product-reviews">
  <h2>{{ block.settings.heading }}</h2>

  <div id="reviews-container" data-product-id="{{ product.id }}"></div>
</div>

<script>
  // Fetch reviews through your app proxy and render them as text nodes (never as raw HTML)
  fetch(`/apps/reviews/api/reviews?product_id={{ product.id }}&limit={{ block.settings.reviews_to_show }}`)
    .then(r => r.json())
    .then(reviews => {
      const container = document.getElementById('reviews-container');
      for (const review of reviews) {
        const item = document.createElement('div');
        item.className = 'review';
        const title = document.createElement('h3');
        title.textContent = review.title;
        const body = document.createElement('p');
        body.textContent = review.content;
        item.append(title, body);
        container.append(item);
      }
    });
</script>

{% stylesheet %}
  .product-reviews {
    padding: 2rem;
  }

  .review {
    margin-bottom: 1.5rem;
    padding-bottom: 1.5rem;
    border-bottom: 1px solid #eee;
  }
{% endstylesheet %}
```

| Block kind | `target` values |
|------------|-----------------|
| App block (inline content, added to a section by the merchant) | `content` (`section` is a legacy value that still works; new app blocks use `content`) |
| App embed block (floating or head/body injection) | `head`, `compliance_head`, `body` |

Enforced limits per theme app extension: 30 blocks, 10 MB for all files, 100 KB of Liquid across all files.

### 7. Webhooks and Events in Apps

Declare app-specific subscriptions in `shopify.app.toml` (see section 1); Shopify syncs them on every `shopify app deploy`. Prefer this to registering shop-specific webhooks in the `afterAuth` hook.

**app/routes/webhooks.app.uninstalled.tsx:**

```tsx
import type { ActionFunctionArgs } from "react-router";
import { authenticate } from "../shopify.server";
import db from "../db.server";

export const action = async ({ request }: ActionFunctionArgs) => {
  const { shop, session, topic } = await authenticate.webhook(request);

  console.log(`Received ${topic} webhook for ${shop}`);

  // Webhook requests can trigger multiple times and after an app has already been uninstalled.
  // If this webhook already ran, the session may have been deleted previously.
  if (session) {
    await db.session.deleteMany({ where: { shop } });
  }

  return new Response();
};
```

`authenticate.webhook` verifies the HMAC signature. Keep one route file per subscription `uri`, and keep webhook routes outside the `app.` layout.

**Events (successor to classic webhooks, generally available with API 2026-10, Shopify CLI 4.83 or later):** configured only in `shopify.app.toml`; they can coexist with classic webhooks.

```toml
[events]
api_version = "2026-10"

  [[events.subscription]]
  handle = "product-price-change"
  topic = "Product"
  actions = ["update"]
  triggers = ["product.variants.price", "product.variants.compareAtPrice"]
  uri = "/webhooks/products/update"
  query = """
  query product_variant_price_change($productId: ID!, $variantsId: ID!) {
    product(id: $productId) {
      id
      title
      status
    }
    productVariant(id: $variantsId) {
      id
      title
      price
      compareAtPrice
    }
  }
  """
  query_filter = "product.status:'ACTIVE'"
```

`triggers` narrow which field changes produce a delivery, `query` defines the payload (a GraphQL Admin API query whose result arrives in `data`), and `query_filter` suppresses deliveries based on that result. See `api-admin.md` for topics and delivery details.

### 8. App Proxy

Create storefront routes that are served by your app.

**shopify.app.toml:**

```toml
[app_proxy]
url = "/api/proxy"
subpath = "reviews"
prefix = "apps"
```

**Result:**

```
https://store.com/apps/reviews → proxies to → https://your-app.com/api/proxy
```

`prefix` is one of `a`, `apps`, `community` or `tools`. Merchants can customize the prefix and subpath, so read the `path_prefix` query parameter instead of hardcoding the path.

**Handle Proxy Requests (app/routes/api.proxy.tsx):**

```tsx
import type { LoaderFunctionArgs } from "react-router";
import { authenticate } from "../shopify.server";

export const loader = async ({ request }: LoaderFunctionArgs) => {
  // Validates the proxy signature; throws if the request did not come from Shopify
  const { storefront, liquid } = await authenticate.public.appProxy(request);

  if (!storefront) {
    return new Response();
  }

  const response = await storefront.graphql(
    `#graphql
      query productTitle {
        products(first: 1) {
          nodes {
            title
          }
        }
      }`,
  );
  const body = await response.json();
  const title = body.data.products.nodes[0].title;

  // Rendered by Shopify in the context of the shop's theme
  return liquid(`Found product ${title} from {{shop.name}}`);
};
```

A response with `Content-Type: application/liquid` is rendered as Liquid with the shop's theme; any other response is returned as is. If the store has not installed the app, `admin` and `storefront` are `undefined`.

### 9. Shopify AI Toolkit and Dev MCP Server

The Shopify AI Toolkit connects AI coding tools to Shopify's developer docs, API schemas and validation. Plugins are the recommended install; the Dev MCP server alone is the `@shopify/dev-mcp` package:

```json
{
  "mcpServers": {
    "shopify-dev-mcp": {
      "command": "npx",
      "args": ["-y", "@shopify/dev-mcp@latest"]
    }
  }
}
```

```bash
# Claude Code
claude mcp add --transport stdio shopify-dev-mcp -- npx -y @shopify/dev-mcp@latest
```

The toolkit and the Dev MCP server send usage data to Shopify by default. Opt out with `OPT_OUT_INSTRUMENTATION=true` or `DO_NOT_TRACK=1` in the environment the AI tool runs in, or by creating the file `~/.config/shopify-ai-toolkit/opt-out`.

### 10. Deployment

Two separate things are deployed:

1. **Configuration and extensions** — `shopify app deploy` creates and releases an app version.
2. **The web app** — you host it on any service that runs JavaScript apps.

```bash
# Build the React Router app
npm run build

# Start in production
NODE_ENV=production npm run start
```

- The template stores sessions with Prisma on SQLite, which works in production only if the app runs as a single instance; otherwise switch the Prisma datasource to a hosted database and run `npm run setup` (`prisma generate && prisma migrate deploy`).
- Set `SHOPIFY_API_KEY`, `SHOPIFY_API_SECRET`, `SHOPIFY_APP_URL`, `SCOPES` and `NODE_ENV=production` on the host; keep secrets in the host's secret store.
- Consider a separate app record for production, with its own configuration in the Dev Dashboard.
- Hosting guides: <https://shopify.dev/docs/apps/launch/deployment>.

## Best Practices

1. **Start from the React Router template** with `shopify app init`
2. **Let the app package handle authentication** - token exchange, session storage, expiring offline tokens
3. **Declare webhooks and Events in `shopify.app.toml`** and verify every delivery
4. **Use Polaris web components** from the versioned CDN channel for admin UI
5. **Use the GraphQL Admin API** - new public apps cannot use REST
6. **Test in a dev store** with `shopify app dev` before deploying
7. **Check `userErrors`** on every mutation
8. **Subscribe to the mandatory compliance topics** before submitting to the App Store
9. **Use app extensions** to surface the app in admin, checkout and themes
10. **Pin the API version** in `shopify.server.ts`, `shopify.app.toml` and every `shopify.extension.toml`, and update it each quarter

## Sources (verified 2026-12)

- <https://shopify.dev/docs/api/shopify-cli> and `/migrate/5-0`, `/app/app-init`, `/app/app-dev` — requirements, install, CLI 5 changes, template flag
- <https://github.com/Shopify/cli/releases> — 5.2.5 (2026-12-15); template deprecation in 5.1.0; new `app logs` in 5.2.0 (<https://shopify.dev/docs/api/shopify-cli/app/app-logs>)
- <https://github.com/Shopify/shopify-app-template-react-router> — `app/shopify.server.ts`, `app/routes/app.tsx`, `app/routes/webhooks.app.uninstalled.tsx`, `shopify.app.toml`, `package.json`, README
- <https://github.com/Shopify/shopify-app-template-remix> — archived November 27, 2026
- <https://github.com/Shopify/shopify-app-js> — `ApiVersion` enum (`packages/apps/shopify-api/lib/types.ts`), Remix package README
- <https://shopify.dev/docs/api/shopify-app-react-router/latest> and `/authenticate/public/app-proxy` — package entry points, routes, app proxy
- <https://github.com/Shopify/polaris-react> — deprecated, archived September 11, 2026
- <https://shopify.dev/docs/api/app-home/latest>, `/web-components`, `/web-components/versioning` — script tags, CDN channels, `polarisUrl`, components
- <https://shopify.dev/changelog/posts/polaris-cdn-2-0-is-now-stable> — Polaris 2.0 stable (October 22, 2026)
- <https://shopify.dev/docs/api/admin-extensions> — Preact, targets, `shopify.extension.toml`
- <https://shopify.dev/docs/apps/build/checkout/migrate-to-web-components> and <https://shopify.dev/docs/api/checkout-ui-extensions/2025-07> — React cutoff, Preact imports
- <https://shopify.dev/docs/apps/build/online-store/theme-app-extensions/configuration> — block targets, limits
- <https://shopify.dev/docs/apps/build/cli-for-apps/app-configuration> and `/test-apps-locally` — TOML reference, dev preview
- <https://shopify.dev/docs/apps/build/online-store/app-proxies> — app proxy configuration
- <https://shopify.dev/docs/apps/build/events-webhooks> — Events versus webhooks
- <https://shopify.dev/docs/apps/build/devmcp> — AI Toolkit, `@shopify/dev-mcp`, telemetry opt-out
- <https://shopify.dev/docs/apps/launch/deployment> — hosting and deployment

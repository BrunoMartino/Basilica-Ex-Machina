---
name: shopify-developer
description: Shopify development reference covering Liquid templating, OS 2.0 themes and theme blocks, the GraphQL Admin and Storefront APIs, apps (React Router template, Polaris web components, App Bridge), Hydrogen, Functions, and performance optimization (API 2026-10, verified 2026-12). Use when working with .liquid files, building Shopify themes or apps, writing GraphQL queries for Shopify, debugging Liquid errors, creating app extensions, replacing retired Shopify Scripts with Functions, or building headless storefronts. Triggers on "Shopify", "Liquid template", "Hydrogen", "Storefront API", "theme development", "Shopify Functions", "Polaris". Do NOT use for non-Shopify e-commerce platforms.
---

# Shopify Developer Reference

API version **2026-10** — latest stable, released October 1, 2026 (checked on shopify.dev in 2026-12). Shopify ships a version every quarter and supports each for at least 12 months; requests to a retired version are answered with the oldest accessible stable version. The older `2026-01` stops being accessible on January 16, 2027 15:00 UTC. Confirm the current version at <https://shopify.dev/docs/api/usage/versioning> before pinning one.

Read only the reference file(s) matching the task — do not load all of them.

## Quick reference

| Item | Value |
|------|-------|
| GraphQL Admin | `POST https://{store}.myshopify.com/admin/api/2026-10/graphql.json` (header `X-Shopify-Access-Token`) |
| Storefront API | `POST https://{store}.myshopify.com/api/2026-10/graphql.json` (tokenless, public token or private token) |
| Customer Account API | discovered at `https://{shop-domain}/.well-known/customer-account-api` (OAuth 2.0 / OIDC) |
| Ajax API (theme) | `/cart.js`, `/cart/add.js`, `/cart/change.js` |
| CLI | `npm install -g @shopify/cli@latest` (CLI 5.x, Node.js 22.12+) · `shopify theme dev --store {store}.myshopify.com` · `shopify app dev` / `deploy` |

Always use **GraphQL Admin, not REST**: the REST Admin API is legacy since October 1, 2024 and new public apps must be GraphQL-only since April 1, 2025. REST still responds, so keep it for maintaining existing integrations only.

## Task → reference file

| Task | Read |
|------|------|
| Writing/debugging `.liquid` | [liquid-syntax.md](references/liquid-syntax.md), [liquid-filters.md](references/liquid-filters.md), [liquid-objects.md](references/liquid-objects.md) |
| Theme building (OS 2.0, sections, theme blocks, JSON templates, settings schema) | [theme-development.md](references/theme-development.md) |
| Admin data (GraphQL, tokens and OAuth, webhooks and Events, rate limits) | [api-admin.md](references/api-admin.md) |
| Storefront/cart operations, Customer Account API | [api-storefront.md](references/api-storefront.md) |
| App building (CLI, React Router template, Polaris web components, App Bridge, extensions) | [app-development.md](references/app-development.md) |
| Custom business rules (Functions; replacing retired Scripts) | [functions.md](references/functions.md) |
| Headless storefronts (Hydrogen 2026-10 library; legacy Hydrogen migration) | [hydrogen.md](references/hydrogen.md) |
| Performance / Core Web Vitals | [performance.md](references/performance.md) |
| Errors: Liquid, API, cart, webhooks | [debugging.md](references/debugging.md) |

## Deprecations

| Deprecated / retired | Replacement | Status |
|----------------------|-------------|--------|
| Shopify Scripts and the Script Editor app | Shopify Functions | Retired June 30, 2026 — scripts no longer run on any store |
| checkout.liquid | Checkout Extensibility | Done |
| REST Admin API | GraphQL Admin API | Legacy since October 1, 2024; GraphQL-only for new public apps since April 1, 2025 |
| Non-expiring offline access tokens | Expiring offline tokens + refresh token | Required for new public apps (April 1, 2026) and all new apps (December 1, 2026) |
| Polaris React | Polaris web components (`s-` tags, loaded from the Shopify CDN) | Deprecated; repository archived September 11, 2026 |
| Remix app template and Remix app package | `shopify-app-template-react-router` + `@shopify/shopify-app-react-router` | Template archived November 27, 2026 |
| React-based checkout / customer account UI extensions | Preact + Polaris web components | 2025-07 was the last API version with React components |
| Legacy Hydrogen (2026-04 and earlier, a Remix / React Router framework) | Hydrogen 2026-10, a framework-agnostic library | Legacy storefronts keep working; migration guide available |
| Liquid `img_url` filter, `include` tag | `image_url` / `image_tag`, `render` | Deprecated |

Not deprecated, but new: **Events** (`[[events.subscription]]` in `shopify.app.toml`, generally available with API 2026-10) are the successor to classic webhooks; classic webhooks keep working.

## Liquid in 10 lines

```liquid
{{ product.title | upcase }}                    {# output + filter #}
{% if product.available %}In stock{% endif %}   {# logic #}
{% assign sale = product.price | times: 0.8 %}  {# assignment #}
{%- if x -%}stripped whitespace{%- endif -%}
{% for product in collection.products limit: 5 %}
  {% render 'product-card', product: product %}
{% endfor %}
{% paginate collection.products by 12 %}
  ... {{ paginate | default_pagination }}
{% endpaginate %}
```

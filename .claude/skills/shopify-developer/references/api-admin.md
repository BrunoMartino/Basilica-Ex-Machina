# Admin API Reference

## API Versions

Shopify releases a new API version every three months, on the first day of the quarter, and supports each stable version for at least 12 months. If a request targets a version that is no longer accessible, Shopify falls forward and answers with the oldest accessible stable version; the `X-Shopify-API-Version` response header shows which version was used.

| Version | Released | Accessible until | Status (2026-12) |
|---------|----------|------------------|------------------|
| 2026-01 | January 1, 2026 | January 16, 2027 15:00 UTC | Stable |
| 2026-04 | April 1, 2026 | April 16, 2027 15:00 UTC | Stable |
| 2026-07 | July 1, 2026 | July 16, 2027 15:00 UTC | Stable |
| **2026-10** | October 1, 2026 | October 16, 2027 15:00 UTC | **Latest stable** |
| 2027-01 | January 1, 2027 | January 16, 2028 15:00 UTC | Release candidate — not for production |

Every example in this skill uses `2026-10`. Check <https://shopify.dev/docs/api/usage/versioning> and the release notes (<https://shopify.dev/changelog/release-notes>) before upgrading.

## GraphQL Admin API

The API for Shopify Admin operations. Use it for all new development.

**Endpoint:**
```
POST https://{store}.myshopify.com/admin/api/2026-10/graphql.json
```

**Headers:**
```javascript
{
  'X-Shopify-Access-Token': '{access_token}',
  'Content-Type': 'application/json'
}
```

**Basic Query:**
```graphql
query GetProducts($first: Int!) {
  products(first: $first) {
    edges {
      node {
        id
        title
        handle
        status
        vendor
        productType

        # Pricing
        priceRangeV2 {
          minVariantPrice { amount currencyCode }
          maxVariantPrice { amount currencyCode }
        }

        # Media (images, video, 3D models)
        media(first: 5) {
          nodes {
            alt
            mediaContentType
            preview {
              image {
                url
              }
            }
          }
        }

        # Variants
        variants(first: 10) {
          edges {
            node {
              id
              title
              sku
              price
              inventoryQuantity
              availableForSale
            }
          }
        }
      }
    }

    pageInfo {
      hasNextPage
      hasPreviousPage
      startCursor
      endCursor
    }
  }
}
```

On the Admin `Product` object, `images`, `featuredImage`, `priceRange` and `bodyHtml` are deprecated: use `media` / `featuredMedia`, `priceRangeV2` and `descriptionHtml`. On `ProductVariant`, `barcode` is deprecated in favour of the `barcodes` connection.

**Variables:**
```json
{
  "first": 10
}
```

**JavaScript Example:**
```javascript
async function getProducts(accessToken, store, limit = 10) {
  const query = `
    query GetProducts($first: Int!) {
      products(first: $first) {
        edges {
          node {
            id
            title
            handle
            priceRangeV2 {
              minVariantPrice { amount currencyCode }
            }
          }
        }
        pageInfo {
          hasNextPage
          endCursor
        }
      }
    }
  `;

  const response = await fetch(
    `https://${store}.myshopify.com/admin/api/2026-10/graphql.json`,
    {
      method: 'POST',
      headers: {
        'X-Shopify-Access-Token': accessToken,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        query,
        variables: { first: limit },
      }),
    }
  );

  const { data, errors } = await response.json();

  if (errors) {
    console.error('GraphQL Errors:', errors);
    throw new Error(errors[0].message);
  }

  return data.products;
}
```

**Common Mutations:**

The `input` argument (`ProductInput`) of `productCreate` and `productUpdate` is deprecated. Use the `product` argument with `ProductCreateInput` / `ProductUpdateInput`.

Create product:
```graphql
mutation CreateProduct($product: ProductCreateInput!) {
  productCreate(product: $product) {
    product {
      id
      title
      handle
    }
    userErrors {
      field
      message
    }
  }
}
```

`productCreate` only creates the product with its initial variant. Create more variants and manage prices with `productVariantsBulkCreate` / `productVariantsBulkUpdate`, or use `productSet` to manage options and variants in one operation.

Update product:
```graphql
mutation UpdateProduct($product: ProductUpdateInput!) {
  productUpdate(product: $product) {
    product {
      id
      title
      status
    }
    userErrors {
      field
      message
    }
  }
}
```

Update variant prices:
```graphql
mutation UpdateVariants($productId: ID!, $variants: [ProductVariantsBulkInput!]!) {
  productVariantsBulkUpdate(productId: $productId, variants: $variants) {
    productVariants {
      id
      price
    }
    userErrors {
      field
      message
    }
  }
}
```

Set metafields (up to 25 per call, atomic):
```graphql
mutation MetafieldsSet($metafields: [MetafieldsSetInput!]!) {
  metafieldsSet(metafields: $metafields) {
    metafields {
      key
      namespace
      value
      createdAt
      updatedAt
    }
    userErrors {
      field
      message
      code
    }
  }
}
```

```json
{
  "metafields": [
    {
      "ownerId": "gid://shopify/Product/20995642",
      "namespace": "my_fields",
      "key": "care_instructions",
      "type": "single_line_text_field",
      "value": "Machine wash cold, tumble dry low"
    }
  ]
}
```

**Changes to check when moving an older integration to 2026-10** (from the release notes; not exhaustive):

- 2026-07: collections use `Collection.sources` with typed `CollectionSource` objects instead of only `Collection.ruleSet`; migrate reads and writes.
- 2026-10: a query that filters by a `metafield` that is not valid for filtering now returns an error instead of silently ignoring the predicate.
- 2026-10: segment query language functions use `MATCHES` / `NOT MATCHES` instead of `= true` / `= false`.
- 2026-10: `ProductVariant.barcode` is deprecated; read the `barcodes` connection.

## REST Admin API (Legacy)

> **Legacy.** The REST Admin API is a legacy API as of October 1, 2024. Since April 1, 2025, all new public apps must be built exclusively with the GraphQL Admin API. REST still responds (its reference is published for `2026-10`), so the examples below are for maintaining existing integrations only — do not start new work on REST.

**Base URL:**
```
https://{store}.myshopify.com/admin/api/2026-10/
```

**Authentication:**
```javascript
headers: {
  'X-Shopify-Access-Token': '{access_token}'
}
```

**Common Endpoints:**

Get products:
```javascript
GET /admin/api/2026-10/products.json?limit=50&status=active

// JavaScript
const response = await fetch(
  `https://${store}.myshopify.com/admin/api/2026-10/products.json?limit=50`,
  {
    headers: {
      'X-Shopify-Access-Token': accessToken,
    },
  }
);

const { products } = await response.json();
```

Get single product:
```javascript
GET /admin/api/2026-10/products/{product_id}.json
```

Create product:
```javascript
POST /admin/api/2026-10/products.json

// Body
{
  "product": {
    "title": "New Product",
    "body_html": "<p>Description</p>",
    "vendor": "My Vendor",
    "product_type": "Shoes",
    "status": "draft"
  }
}
```

Update product:
```javascript
PUT /admin/api/2026-10/products/{product_id}.json

// Body
{
  "product": {
    "id": 123456789,
    "title": "Updated Title"
  }
}
```

Get orders:
```javascript
GET /admin/api/2026-10/orders.json?status=any&limit=50
```

Get customers:
```javascript
GET /admin/api/2026-10/customers.json?limit=50
```

**REST rate limit:** 40 requests per app per store per minute, replenished at 2 requests per second, multiplied by 10 for Shopify Plus stores. Past the limit the API returns `429 Too Many Requests` with a `Retry-After` header; every response carries `X-Shopify-Shop-Api-Call-Limit` (for example `40/40`).

## Authentication and Access Tokens

### Where apps are created

Custom apps can no longer be created in the Shopify admin. Create apps in the Dev Dashboard (<https://dev.shopify.com/dashboard/>) or with Shopify CLI. Existing admin-created custom apps ("legacy custom apps") keep working.

### Token types

| Token | Lifetime | Notes |
|-------|----------|-------|
| Expiring offline access token | 1 hour (`expires_in` is `3600`) | Comes with a refresh token; required for new apps (see below) |
| Refresh token for an expiring offline token | 90 days when issued (`refresh_token_expires_in` is `7776000`) | Starts with `shprt_`; each refresh returns a new pair |
| Non-expiring offline access token | Until uninstall or revocation | Only for apps created before the deadlines below |
| Client credentials grant token | 24 hours (`expires_in` is `86399`) for a store in your organization | No refresh token; request again |

Offline and online access tokens are opaque strings that begin with `shpat_`. Read `expires_in` from the token response instead of hard-coding a duration.

**Expiring offline tokens are required** for public apps created on or after April 1, 2026 and for all other apps (custom apps, merchant-created apps) created on or after December 1, 2026. Public apps that still use non-expiring offline tokens are delisted and blocked from new installs on January 1, 2027. Shopify's app templates and libraries handle this for you (`future.expiringOfflineAccessTokens` in the React Router template).

Embedded apps built with the Shopify app packages get tokens through **token exchange** (grant type `urn:ietf:params:oauth:grant-type:token-exchange`) and Shopify managed installation; you do not write the redirect flow yourself. The authorization code grant below is for apps that are not embedded or do not use those libraries.

### Authorization code grant

**Step 1: Authorization Request**
```
GET https://{shop}.myshopify.com/admin/oauth/authorize?
  client_id={client_id}&
  scope={scopes}&
  redirect_uri={redirect_uri}&
  state={nonce}
```

`redirect_uri` must exactly match a redirect URI configured in the Dev Dashboard or in `shopify.app.toml`. Store the `state` nonce to verify it in the next step.

**Scopes:**
```javascript
const scopes = [
  'read_products',
  'write_products',
  'read_orders',
  'write_orders',
  'read_customers',
  'write_customers',
  'read_inventory',
  'write_inventory',
].join(',');
```

**Step 2: Validate the Callback**
```javascript
// Shopify redirects to:
// {redirect_uri}?code={authorization_code}&hmac={hmac}&shop={shop}&state={nonce}&timestamp={timestamp}

// 1. Compare `state` with the stored nonce.
// 2. Verify the HMAC: remove `hmac`, sort the remaining parameters, hash with the client secret.
function verifyHmac(query, clientSecret) {
  const { hmac, ...params } = query;

  const message = Object.keys(params)
    .sort()
    .map(key => `${key}=${params[key]}`)
    .join('&');

  const digest = crypto
    .createHmac('sha256', clientSecret)
    .update(message)
    .digest('hex');

  const a = Buffer.from(digest, 'hex');
  const b = Buffer.from(hmac, 'hex');
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}
// 3. Validate that `shop` is a valid shop domain before using it.
```

**Step 3: Exchange Code for an Expiring Offline Token**
```javascript
async function getAccessToken(shop, code, clientId, clientSecret) {
  const response = await fetch(
    `https://${shop}/admin/oauth/access_token`,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        'Accept': 'application/json',
      },
      body: new URLSearchParams({
        client_id: clientId,
        client_secret: clientSecret,
        code,
        expiring: '1', // request an expiring offline token
      }),
    }
  );

  // { access_token, scope, expires_in: 3600, refresh_token: "shprt_...", refresh_token_expires_in: 7776000 }
  return response.json();
}
```

Store `access_token` and `refresh_token` securely on the backend, with both expiry values.

**Step 4: Refresh Before Expiry**
```javascript
async function refreshAccessToken(shop, refreshToken, clientId, clientSecret) {
  const response = await fetch(
    `https://${shop}/admin/oauth/access_token`,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        'Accept': 'application/json',
      },
      body: new URLSearchParams({
        client_id: clientId,
        client_secret: clientSecret,
        grant_type: 'refresh_token',
        refresh_token: refreshToken,
      }),
    }
  );

  // Returns a new access token AND a new refresh token: store both.
  return response.json();
}
```

If a refresh request times out or returns a transient `5xx`, retry with the refresh token you still hold. For an online (per-user) token, append `&grant_options[]=per-user` to the authorization URL.

## Rate Limiting

The GraphQL Admin API is limited by calculated query cost, per combination of app and store, with a leaky bucket.

| Plan | Restore rate | Bucket size |
|------|--------------|-------------|
| Standard | 100 points/second | 2,000 points |
| Advanced | 200 points/second | 4,000 points |
| Shopify Plus | 1,000 points/second | 20,000 points |
| Shopify for enterprise (Commerce Components) | 2,000 points/second | 40,000 points |

- A single query may not exceed 1,000 points, regardless of plan (`MAX_COST_EXCEEDED`).
- Default costs: scalar and enum 0, object 1, connection sized by `first` / `last`, mutation 10.
- The bucket must hold the requested cost before execution; the difference between requested and actual cost is refunded afterwards.
- Input arguments that accept an array have a maximum size of 250.
- Shopify can temporarily lower limits when the platform is under load.

**Check the throttle state** (returned in the response body, under `extensions`):
```javascript
const { data, errors, extensions } = await response.json();

// extensions.cost = {
//   requestedQueryCost: 101,
//   actualQueryCost: 46,
//   throttleStatus: { maximumAvailable: 2000, currentlyAvailable: 1954, restoreRate: 100 }
// }
const { currentlyAvailable, restoreRate } = extensions.cost.throttleStatus;

if (currentlyAvailable < 200) {
  // Approaching the limit: wait for the bucket to restore
  await delay(Math.ceil((200 - currentlyAvailable) / restoreRate) * 1000);
}
```

Add the header `Shopify-GraphQL-Cost-Debug=1` to get a per-field cost breakdown.

**Implement Retry Logic:**

GraphQL can return `200 OK` for errors that REST would report as 4xx or 5xx. Throttling surfaces as an error with `extensions.code` set to `THROTTLED` (the GraphQL equivalent of 429), so check the body as well as the status.

```javascript
async function graphqlWithRetry(url, options, maxRetries = 3) {
  for (let attempt = 0; attempt < maxRetries; attempt++) {
    const response = await fetch(url, options);

    if (response.status === 429 || response.status >= 500) {
      await delay(1000 * Math.pow(2, attempt)); // Exponential backoff
      continue;
    }

    const body = await response.json();
    const throttled = body.errors?.some(
      error => error.extensions?.code === 'THROTTLED'
    );

    if (throttled) {
      const status = body.extensions?.cost?.throttleStatus;
      const waitSeconds = status
        ? Math.ceil((status.maximumAvailable - status.currentlyAvailable) / status.restoreRate)
        : Math.pow(2, attempt);
      await delay(waitSeconds * 1000);
      continue;
    }

    return body;
  }

  throw new Error('Max retries exceeded');
}

function delay(ms) {
  return new Promise(resolve => setTimeout(resolve, ms));
}
```

## Webhooks

Event-driven notifications for app integrations. Deliveries go to an HTTPS endpoint, Google Cloud Pub/Sub or Amazon EventBridge, all through one `uri` field.

**Common Topics:**
```javascript
// Product events
'products/create'
'products/update'
'products/delete'

// Order events
'orders/create'
'orders/updated'
'orders/paid'
'orders/fulfilled'
'orders/cancelled'

// Customer events
'customers/create'
'customers/update'
'customers/delete'

// Cart events
'carts/create'
'carts/update'

// Inventory events
'inventory_levels/update'

// App events
'app/uninstalled'
'app/scopes_update'

// Mandatory compliance topics (apps distributed through the Shopify App Store)
'customers/data_request'
'customers/redact'
'shop/redact'
```

### App-specific subscriptions (recommended)

Declared in `shopify.app.toml` and applied to every shop that installs the app; deployed with `shopify app deploy`. Choose this unless topics, delivery URIs or filters must differ between shops.

```toml
[webhooks]
api_version = "2026-10"

  [[webhooks.subscriptions]]
  topics = ["orders/create"]
  uri = "/webhooks/orders"   # relative path, HTTPS URL, pubsub://{project-id}:{topic-id}, or an EventBridge ARN

  [[webhooks.subscriptions]]
  topics = ["products/update"]
  uri = "/webhooks/products"
  # optional: deliver only matching events
  filter = "status:active AND (product_type:Music OR product_type:Movies) AND variants.price:>=100"
  # optional: trim the payload
  include_fields = ["id", "variants.id", "variants.price", "updated_at"]

  [[webhooks.subscriptions]]
  compliance_topics = ["customers/data_request", "customers/redact", "shop/redact"]
  uri = "/webhooks/compliance"
```

Compliance topics can only be configured in the app configuration file or the Dev Dashboard, not through the Admin API.

### Shop-specific subscriptions (GraphQL)

```graphql
mutation webhookSubscriptionCreate($topic: WebhookSubscriptionTopic!, $webhookSubscription: WebhookSubscriptionInput!) {
  webhookSubscriptionCreate(topic: $topic, webhookSubscription: $webhookSubscription) {
    webhookSubscription {
      id
      topic
      uri
    }
    userErrors {
      field
      message
    }
  }
}
```

**Variables:**
```json
{
  "topic": "ORDERS_CREATE",
  "webhookSubscription": {
    "uri": "https://your-app.com/webhooks/orders"
  }
}
```

For Google Pub/Sub set `uri` to `pubsub://{project-id}:{topic-id}`; for Amazon EventBridge set it to the ARN. `WebhookSubscription.callbackUrl` and `endpoint`, the `callbackUrl` input field, and the separate Pub/Sub and EventBridge subscription mutations are deprecated. Shop-specific subscriptions use the webhooks API version of the app's active version, not the version in the request URL.

### Handle a webhook (Node.js/Express)

```javascript
const express = require('express');
const crypto = require('crypto');
const app = express();

const appClientSecret = process.env.CLIENT_SECRET;

// HMAC verification needs the raw body: do not parse it as JSON first
app.use(express.raw({ type: '*/*' }));

app.post('/webhooks/orders', (req, res) => {
  const shopifyHmac = req.headers['x-shopify-hmac-sha256'] || '';
  const calculatedHmacDigest = crypto
    .createHmac('sha256', appClientSecret)
    .update(req.body)
    .digest('base64');
  const calculatedHmacBuffer = Buffer.from(calculatedHmacDigest, 'base64');
  const shopifyHmacBuffer = Buffer.from(shopifyHmac, 'base64');
  const hmacValid =
    calculatedHmacBuffer.length === shopifyHmacBuffer.length &&
    crypto.timingSafeEqual(calculatedHmacBuffer, shopifyHmacBuffer);

  if (!hmacValid) {
    return res.status(401).send('HMAC validation failed.');
  }

  // Acknowledge first, then process asynchronously (queue)
  res.sendStatus(200);

  const order = JSON.parse(req.body.toString('utf8'));
  enqueueOrder(req.headers['x-shopify-webhook-id'], order);
});
```

Delivery rules for HTTPS:

- Respond with a `200`-range status. Anything else, including 3XX, is an error. Shopify has a one-second connection timeout and a five-second timeout for the entire request.
- A failed delivery is retried 8 times over the next 4 hours. After 8 consecutive failures, a subscription created through the Admin API is deleted automatically.
- The same delivery can arrive more than once. Make processing idempotent, or deduplicate on the `X-Shopify-Webhook-Id` header.
- After rotating the client secret it can take up to an hour for the HMAC digest to use the new secret.

### Events (successor to classic webhooks)

Events are generally available with API version `2026-10` (announced October 1, 2026): a declarative replacement for classic webhooks with field-level triggers, a custom GraphQL payload and conditional filters. Existing classic webhook integrations continue to work, both can coexist in the same app, and no end date for classic webhooks has been announced.

```toml
[events]
api_version = "2026-10"

  [[events.subscription]]
  handle = "collection-membership"
  topic = "Collection"
  actions = ["update"]
  triggers = ["collection.products"]
  uri = "/api/events/collections"
  query = """
    query CollectionMembership($collectionId: ID!, $productsId: ID!) {
      collection(id: $collectionId) {
        id
        hasProduct(id: $productsId)
      }
    }
  """
```

| Field | Purpose |
|-------|---------|
| `handle` | Unique identifier of the subscription; included in the payload and headers |
| `topic` + `actions` | The resource (`Product`, `Collection`, …) and the lifecycle transitions (`create`, `update`, `delete`) |
| `triggers` | Field paths that narrow `update` deliveries to specific field changes |
| `query` | GraphQL Admin API operation whose result arrives in the delivery's `data` field |
| `query_filter` | Expression evaluated on the query result to suppress deliveries |
| `uri` | HTTPS URL, relative path, Google Pub/Sub URI or Amazon EventBridge ARN |

- Configuration is `shopify.app.toml` only (Shopify CLI 4.83 or later); there is no Admin API for Events subscriptions.
- Topics at general availability (18): `Product`, `Collection`, `Customer`, `Company`, `Order`, `FulfillmentOrder`, `Refund`, `Return`, `InventoryItem`, `InventoryShipment`, `InventoryTransfer`, `Location`, `Article`, `Blog`, `Page`, `MetafieldDefinition`, `Metaobject`, `MetaobjectDefinition`. Keep classic webhooks for everything else.
- The payload carries `topic`, `action`, `handle`, `data`, `fields_changed` (`added` / `updated` / `removed`) and `query_variables`.
- Events deliveries are signed in the `Shopify-Hmac-Sha256` header (classic webhooks use `X-Shopify-Hmac-Sha256`); deduplicate on `Shopify-Webhook-Id`.

## Common Patterns

### Pagination (GraphQL)

```javascript
async function getAllProducts(accessToken, store) {
  const endpoint = `https://${store}.myshopify.com/admin/api/2026-10/graphql.json`;
  let allProducts = [];
  let hasNextPage = true;
  let cursor = null;

  while (hasNextPage) {
    const query = `
      query GetProducts($first: Int!, $after: String) {
        products(first: $first, after: $after) {
          edges {
            node { id title }
          }
          pageInfo {
            hasNextPage
            endCursor
          }
        }
      }
    `;

    const response = await fetch(endpoint, {
      method: 'POST',
      headers: {
        'X-Shopify-Access-Token': accessToken,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        query,
        variables: { first: 50, after: cursor },
      }),
    });

    const { data } = await response.json();
    allProducts.push(...data.products.edges.map(e => e.node));

    hasNextPage = data.products.pageInfo.hasNextPage;
    cursor = data.products.pageInfo.endCursor;
  }

  return allProducts;
}
```

### Error Handling

```javascript
async function safeApiCall(endpoint, accessToken, query, variables) {
  try {
    const response = await fetch(endpoint, {
      method: 'POST',
      headers: {
        'X-Shopify-Access-Token': accessToken,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ query, variables }),
    });

    if (!response.ok) {
      throw new Error(`HTTP ${response.status}: ${response.statusText}`);
    }

    // GraphQL can return HTTP 200 with an `errors` array
    const { data, errors } = await response.json();

    if (errors) {
      console.error('GraphQL Errors:', errors);
      throw new Error(errors[0].message);
    }

    return data;
  } catch (error) {
    console.error('API Error:', error);
    throw error;
  }
}
```

## Best Practices

1. **Pin the API version** - use the latest stable (2026-10) and update each quarter
2. **Handle throttling** - read `extensions.cost.throttleStatus`, back off on `THROTTLED`
3. **Verify webhook and Events HMAC** against the raw body - security critical
4. **Use GraphQL, not REST** - REST is legacy and closed to new public apps
5. **Request only needed fields** - lowers query cost and response size
6. **Handle errors gracefully** - check `errors` and `userErrors`, even on HTTP 200
7. **Use expiring offline tokens** and refresh them before `expires_in` elapses; never expose tokens in client code
8. **Use minimum necessary scopes** - security best practice
9. **Prefer app-specific subscriptions** in `shopify.app.toml` over Admin API subscriptions
10. **Respond to webhooks within five seconds** - acknowledge, then process from a queue

## Sources (verified 2026-12)

- <https://shopify.dev/docs/api/usage/versioning> — version table, cadence, fall-forward
- <https://shopify.dev/docs/api/admin-rest> — REST legacy wording and dates, REST limits
- <https://shopify.dev/docs/api/admin-graphql/latest> — endpoint, `THROTTLED`, HTTP 200 errors
- <https://shopify.dev/docs/apps/build/apis/graphql-admin/rate-limits> — per-plan restore rates, single query limit, `throttleStatus`
- <https://shopify.dev/docs/api/admin-graphql/latest/mutations/productCreate>, `/productUpdate`, `/metafieldsSet`, `/webhookSubscriptionCreate`; `/objects/Product`, `/objects/ProductVariant`, `/objects/WebhookSubscription`; `/input-objects/WebhookSubscriptionInput` — inputs and deprecated fields
- <https://shopify.dev/changelog/release-notes/2026-07> and `/2026-10` — changes listed above
- <https://shopify.dev/docs/apps/build/authentication-authorization/access-tokens/offline-access-tokens> and `/authorization-code-grant` — token lifetimes, deadlines, `expiring=1`, refresh request
- <https://shopify.dev/changelog/posts/expiring-offline-access-tokens-required-for-public-apps-april-1-2026> and <https://shopify.dev/changelog/posts/expiring-offline-access-tokens-required-for-new-custom-apps-as-of-december-1-2026>
- <https://shopify.dev/docs/apps/build/webhooks/subscribe> and `/subscribe/https` — subscription types, `uri`, HMAC sample, timeouts, retries
- <https://shopify.dev/changelog/blog/next-generation-events-are-now-generally-available>, <https://shopify.dev/docs/apps/build/events-webhooks>, <https://shopify.dev/docs/apps/build/cli-for-apps/app-configuration> — Events
- Not re-checked in this pass: the full list of classic webhook topics and access scopes shown above, and the REST request bodies

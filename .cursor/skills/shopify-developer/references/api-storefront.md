# Storefront and Ajax API Reference

## Storefront API

API for headless and custom storefronts. Examples use version `2026-10`.

**Endpoint:**
```
POST https://{store}.myshopify.com/api/2026-10/graphql.json
```

### Authentication

The Storefront API supports tokenless access and two kinds of token-based access.

**1. Tokenless access (no token)**
- Covers products and collections, selling plans, search, pages / blogs / articles, and cart (read and write)
- Query complexity limit of 1,000 (calculated like GraphQL Admin API query cost); a more complex query returns an error
- Product tags, metaobjects and metafields, menus (Online Store navigation) and customers require a token

```javascript
{
  'Content-Type': 'application/json'
}
```

**2. Public access token (client-side)**
- For browsers and mobile apps, where the token is visible to buyers
- Create it with the `storefrontAccessTokenCreate` mutation on the GraphQL Admin API, or get one from the Headless channel
- Capacity scales with the number of buyers, based on their IP address

```javascript
{
  'Content-Type': 'application/json',
  'X-Shopify-Storefront-Access-Token': '{public_token}'
}
```

**3. Private access token (server-side)**
- For servers and other private contexts (for example a Hydrogen backend); never expose it to the client
- Get it from the Headless channel (which provides public and private tokens), or create a delegate access token for a custom app
- When the request results from buyer traffic, also send the buyer's IP address; without it Shopify cannot tell buyers apart, which can cause throttling and weaker bot protection

```javascript
{
  'Content-Type': 'application/json',
  'Shopify-Storefront-Private-Token': '{private_token}',
  'Shopify-Storefront-Buyer-IP': '{buyer_ip}' // case-sensitive; omit for non-buyer traffic such as a static build
}
```

A delegate access token is a way for a custom app to obtain a private token; it is not a customer token. Customer-scoped data goes through the [Customer Account API](#customer-account-api).

**Limits:** no fixed request-per-minute limit for buyer traffic; automated traffic and checkout creation are limited. An app can have at most 100 active storefront access tokens per shop. Rotate expiring private tokens with an overlap window.

### Query Products

```graphql
query GetProducts($first: Int!) {
  products(first: $first) {
    edges {
      node {
        id
        title
        handle
        description
        priceRange {
          minVariantPrice { amount currencyCode }
          maxVariantPrice { amount currencyCode }
        }
        images(first: 3) {
          edges {
            node {
              url
              altText
            }
          }
        }
        variants(first: 10) {
          edges {
            node {
              id
              title
              price { amount currencyCode }
              availableForSale
              sku
            }
          }
        }
      }
    }
  }
}
```

### Cart Operations

Create cart:
```graphql
mutation CreateCart($input: CartInput!) {
  cartCreate(input: $input) {
    cart {
      id
      checkoutUrl
      lines(first: 10) {
        edges {
          node {
            id
            quantity
            merchandise {
              ... on ProductVariant {
                id
                title
                price { amount }
              }
            }
          }
        }
      }
      cost {
        totalAmount { amount currencyCode }
        subtotalAmount { amount }
      }
    }
    userErrors {
      field
      message
    }
  }
}
```

`CartCost.totalTaxAmount` and `totalDutyAmount` are deprecated; do not select them.

Add to cart:
```graphql
mutation AddToCart($cartId: ID!, $lines: [CartLineInput!]!) {
  cartLinesAdd(cartId: $cartId, lines: $lines) {
    cart {
      id
      lines(first: 10) {
        edges {
          node {
            id
            quantity
          }
        }
      }
    }
    userErrors {
      field
      message
    }
  }
}
```

Up to 250 lines can be added in a single `cartLinesAdd` request.

## Ajax API (Theme-Only)

JavaScript API for cart operations in themes.

**Get Cart:**
```javascript
fetch('/cart.js')
  .then(response => response.json())
  .then(cart => {
    console.log('Cart:', cart);
    console.log('Item count:', cart.item_count);
    console.log('Total:', cart.total_price);
    console.log('Items:', cart.items);
  });
```

**Add to Cart:**
```javascript
fetch('/cart/add.js', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({
    id: variantId,              // Required: variant ID
    quantity: 1,                 // Optional: default 1
    properties: {                // Optional: custom data
      'Gift wrap': 'Yes',
      'Note': 'Happy Birthday!'
    }
  })
})
  .then(response => response.json())
  .then(item => {
    console.log('Added to cart:', item);
  })
  .catch(error => {
    console.error('Error:', error);
  });
```

**Update Cart:**
```javascript
fetch('/cart/change.js', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({
    line: 1,          // Line item index (1-based)
    quantity: 2       // New quantity (0 = remove)
  })
})
  .then(response => response.json())
  .then(cart => console.log('Updated cart:', cart));
```

**Clear Cart:**
```javascript
fetch('/cart/clear.js', { method: 'POST' })
  .then(response => response.json())
  .then(cart => console.log('Cart cleared'));
```

**Update Cart Attributes:**
```javascript
fetch('/cart/update.js', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({
    attributes: {
      'gift_wrap': 'true',
      'gift_message': 'Happy Birthday!'
    },
    note: 'Please handle with care'
  })
})
  .then(response => response.json())
  .then(cart => console.log('Cart updated'));
```

## Customer Account API

GraphQL API for customer-scoped data (customers, orders, payments, fulfillment, discounts, refunds, metafields) in custom storefronts and apps. It is versioned like the other APIs (`2026-10` is current). Legacy customer accounts are deprecated; build on the Customer Account API.

**Endpoint:** do not hardcode it. Discover it on the storefront domain:

```javascript
// Authentication endpoints (authorization, token, logout) in OpenID Connect discovery format
const openid = await fetch(`https://${shopDomain}/.well-known/openid-configuration`).then(r => r.json());

// Customer Account API endpoints
const apiConfig = await fetch(`https://${shopDomain}/.well-known/customer-account-api`).then(r => r.json());
// {
//   "graphql_api": "https://shopify.com/{shop_id}/account/customer/api/{LATEST_API_VERSION}/graphql",
//   "mcp_api": "https://shopify.com/{shop_id}/account/customer/api/mcp"
// }
// URLs use https://shopify.com/{shop_id}/account by default, or the shop's custom customer accounts domain.
```

**Authentication:** OAuth 2.0 / OpenID Connect, not Storefront API customer access tokens.
- Confidential clients (server-side) authenticate with a client secret; public clients (browser, mobile) use PKCE
- Request the scope `openid email customer-account-api:full`
- Use the `state` parameter against CSRF and a `nonce` against replay; the token response includes an `id_token`

**Key operations:**
- Customer profile and addresses
- Order history and tracking
- Authenticating buyers into checkout

Hydrogen wraps this flow in `@shopify/hydrogen/customer-account` (see `hydrogen.md`). Reference: <https://shopify.dev/docs/api/customer/latest>.

## Sources (verified 2026-12)

- <https://shopify.dev/docs/api/storefront/latest> — endpoint, tokenless / public / private access, headers, limits
- <https://shopify.dev/docs/api/storefront/latest/mutations/cartCreate>, `/cartLinesAdd`, `/objects/CartCost` — cart mutation inputs, deprecated cost fields
- <https://shopify.dev/docs/api/customer/latest> — discovery endpoints, OAuth clients, scopes
- <https://shopify.dev/docs/storefronts/headless/building-with-the-customer-account-api> — scope of the API, versioning
- <https://help.shopify.com/en/manual/customers/customer-accounts/legacy-customer-accounts> — legacy customer accounts deprecated
- Not re-checked in this pass: the Ajax API section and the field selection of the product query example

# Shopify Functions Reference

Shopify Functions customize Shopify's backend logic (discounts, delivery, payments, cart, validation). They run in a WebAssembly sandbox with strict resource limits.

**Shopify Scripts are gone.** Shopify Scripts and the Script Editor app were retired on June 30, 2026, and scripts no longer run on any store. Discounts, shipping and delivery options, and payment methods are customized with apps that provide functions. See [Replacing retired Scripts](#replacing-retired-scripts).

## Overview

| Item | Value |
|------|-------|
| Runtime | WebAssembly (Wasm) |
| Languages | Rust (recommended and strongly preferred), JavaScript / TypeScript (compiled by Shopify CLI with Javy, ECMAScript 2020), any other language that compiles to Wasm and meets the WebAssembly API (for example Zig, TinyGo) |
| Input / Output | JSON: the result of your GraphQL input query in, a list of operations out |
| API version | 2026-10 |
| Availability | Public App Store apps with functions: stores on any plan. Custom apps with functions: Shopify Plus only |

### Limits

Fixed limits (all functions):

| Resource | Limit |
|----------|-------|
| Compiled binary size | 256 KiB (262,144 bytes) |
| Runtime linear memory | 10 MiB (10,485,760 bytes) |
| Runtime stack memory | 512 kB |
| Logs written | 1 kB (truncated) |

Dynamic limits (carts with up to 200 line items; they scale proportionally above 200 lines):

| Resource | Limit |
|----------|-------|
| Execution instruction count | 11 million instructions |
| Function input | 128 kB |
| Function output | 40 kB |

Input query limits: maximum size 3000 bytes (excluding comments); maximum calculated query cost 30 (a field returning a `Metafield` costs 3, `hasAnyTag` costs 3); metafields with values over 10,000 bytes are not returned; list arguments and list variables cannot exceed 100 elements.

Other rules: no nondeterminism (no randomness, no clock); no debugging through `STDOUT` / `STDERR` (use logs); an app can only reference its own functions in Admin API mutations.

## Function APIs

| Function API | Purpose | Runs at |
|--------------|---------|---------|
| Cart Transform | Merge, expand or update cart lines | Cart lines |
| Discount | One function for product, order and shipping discounts | Cart line discounts and delivery discounts |
| Fulfillment Constraints | Constrain fulfillment locations | Fulfillment groups |
| Order Routing Location Rule | Custom order routing | Fulfillment groups |
| Delivery Customization | Hide, reorder or rename delivery options | Delivery methods |
| Payment Customization | Hide, reorder or rename payment methods | Payment methods |
| Cart and Checkout Validation | Validate the cart at checkout | Verification |

The Pickup Point Delivery Option Generator and Local Pickup Delivery Option Generator APIs are documented under the `unstable` version.

The separate Product Discount, Order Discount and Shipping Discount Function APIs are deprecated and merged into the **Discount Function API**:

| Deprecated API | Discount Function API target | Result type |
|----------------|------------------------------|-------------|
| Product Discount, Order Discount | `cart.lines.discounts.generate.run` | `CartLinesDiscountsGenerateRunResult` |
| Shipping Discount | `cart.delivery-options.discounts.generate.run` | `CartDeliveryOptionsDiscountsGenerateRunResult` |

Input and output changes when moving to the Discount Function API: `discountNode` becomes `discount`; `discounts` becomes `operations` (`productDiscountsAdd`, `orderDiscountsAdd`, `deliveryDiscountsAdd`, `enteredDiscountCodesAccept`, `enteredDiscountCodesReject`); `discountApplicationStrategy` becomes a `selectionStrategy` per operation; product discounts target a `cartLine` by cart line ID instead of a `productVariant`.

A store can have at most 25 active discount functions. If a discount function run fails, Shopify discards that run's output and checkout continues.

## Getting Started

### Create a Function

```bash
# Generate a discount function (choose Rust or JavaScript when prompted)
shopify app generate extension --template discount --name my-discount

# Structure created (JavaScript):
extensions/my-discount/
├── src/
│   ├── index.js                                        # Re-exports every target function
│   ├── cart_lines_discounts_generate_run.js            # Cart run target logic
│   ├── cart_lines_discounts_generate_run.graphql       # Its input query
│   ├── cart_delivery_options_discounts_generate_run.js
│   └── cart_delivery_options_discounts_generate_run.graphql
├── generated/api.ts          # Types generated from schema + input queries
├── schema.graphql            # Function API schema
├── package.json
└── shopify.extension.toml

# Rust: src/main.rs + one .rs and one .graphql per target, plus Cargo.toml
```

### Input Query

Define what data your function receives. Request only the fields you need.

```graphql
# src/cart_lines_discounts_generate_run.graphql
query CartInput {
  cart {
    lines {
      id
      cost {
        subtotalAmount {
          amount
        }
      }
    }
  }
  discount {
    discountClasses
  }
}
```

Read merchant configuration from a metafield on `discount` (`metafield(namespace:, key:) { value }`), or from input variables.

### JavaScript Implementation

```javascript
// src/cart_lines_discounts_generate_run.js
import {
  DiscountClass,
  OrderDiscountSelectionStrategy,
  ProductDiscountSelectionStrategy,
} from "../generated/api";

export function cartLinesDiscountsGenerateRun(input) {
  if (!input.cart.lines.length) {
    throw new Error("No cart lines found");
  }

  const hasOrderDiscountClass = input.discount.discountClasses.includes(
    DiscountClass.Order,
  );
  const hasProductDiscountClass = input.discount.discountClasses.includes(
    DiscountClass.Product,
  );

  if (!hasOrderDiscountClass && !hasProductDiscountClass) {
    return {operations: []};
  }

  const maxCartLine = input.cart.lines.reduce((maxLine, line) => {
    if (line.cost.subtotalAmount.amount > maxLine.cost.subtotalAmount.amount) {
      return line;
    }
    return maxLine;
  }, input.cart.lines[0]);

  const operations = [];

  if (hasOrderDiscountClass) {
    operations.push({
      orderDiscountsAdd: {
        candidates: [
          {
            message: "10% OFF ORDER",
            targets: [{orderSubtotal: {excludedCartLineIds: []}}],
            value: {percentage: {value: 10}},
          },
        ],
        selectionStrategy: OrderDiscountSelectionStrategy.First,
      },
    });
  }

  if (hasProductDiscountClass) {
    operations.push({
      productDiscountsAdd: {
        candidates: [
          {
            message: "20% OFF PRODUCT",
            targets: [{cartLine: {id: maxCartLine.id}}],
            value: {percentage: {value: 20}},
          },
        ],
        selectionStrategy: ProductDiscountSelectionStrategy.First,
      },
    });
  }

  return {operations};
}
```

```javascript
// src/index.js
export * from "./cart_lines_discounts_generate_run";
export * from "./cart_delivery_options_discounts_generate_run";
```

Shopify CLI recognizes a JavaScript function by `src/index.js` or `src/index.ts`, which must export each target's function. Use `@shopify/shopify_function` 2.0.0 or higher with the latest Shopify CLI. Javy does not run the JavaScript event loop: `async` / `await` and promises compile but do not behave as on a server.

### Rust Implementation

```rust
// src/main.rs
use std::process;
pub mod cart_delivery_options_discounts_generate_run;
pub mod cart_lines_discounts_generate_run;
use shopify_function::typegen;

#[typegen("schema.graphql")]
pub mod schema {
    #[query("src/cart_delivery_options_discounts_generate_run.graphql")]
    pub mod cart_delivery_options_discounts_generate_run {}

    #[query("src/cart_lines_discounts_generate_run.graphql")]
    pub mod cart_lines_discounts_generate_run {}
}

fn main() {
    eprintln!("Please invoke a named export.");
    process::exit(1);
}
```

```rust
// src/cart_lines_discounts_generate_run.rs
use super::schema;
use shopify_function::prelude::*;
use shopify_function::Result;

#[shopify_function]
fn cart_lines_discounts_generate_run(
    input: schema::cart_lines_discounts_generate_run::Input,
) -> Result<schema::CartLinesDiscountsGenerateRunResult> {
    let max_cart_line = input
        .cart()
        .lines()
        .iter()
        .max_by(|a, b| {
            a.cost()
                .subtotal_amount()
                .amount()
                .partial_cmp(b.cost().subtotal_amount().amount())
                .unwrap_or(std::cmp::Ordering::Equal)
        })
        .ok_or("No cart lines found")?;

    let has_product_discount_class = input
        .discount()
        .discount_classes()
        .contains(&schema::DiscountClass::Product);

    if !has_product_discount_class {
        return Ok(schema::CartLinesDiscountsGenerateRunResult { operations: vec![] });
    }

    let operations = vec![schema::CartOperation::ProductDiscountsAdd(
        schema::ProductDiscountsAddOperation {
            selection_strategy: schema::ProductDiscountSelectionStrategy::First,
            candidates: vec![schema::ProductDiscountCandidate {
                targets: vec![schema::ProductDiscountCandidateTarget::CartLine(
                    schema::CartLineTarget {
                        id: max_cart_line.id().clone(),
                        quantity: None,
                    },
                )],
                message: Some("20% OFF PRODUCT".to_string()),
                value: schema::ProductDiscountCandidateValue::Percentage(schema::Percentage {
                    value: Decimal(20.0),
                }),
                associated_discount_code: None,
                prerequisites: None,
            }],
        },
    )];

    Ok(schema::CartLinesDiscountsGenerateRunResult { operations })
}
```

Rust requirements: latest stable Rust with the `wasm32-unknown-unknown` target (`rustup target add wasm32-unknown-unknown`), Shopify CLI 3.85.0 or higher, and `shopify_function` crate 2.0.0 or higher. Use `log!` instead of `eprintln!` for function logs.

## Configuration

### shopify.extension.toml

```toml
api_version = "2026-10"

[[extensions]]
name = "t:name"
handle = "my-discount"
type = "function"
description = "t:description"

  [[extensions.targeting]]
  target = "cart.lines.discounts.generate.run"
  input_query = "src/cart_lines_discounts_generate_run.graphql"
  export = "cart-lines-discounts-generate-run"      # JavaScript: kebab-case
  # export = "cart_lines_discounts_generate_run"    # Rust: the #[shopify_function] name

  [[extensions.targeting]]
  target = "cart.delivery-options.discounts.generate.run"
  input_query = "src/cart_delivery_options_discounts_generate_run.graphql"
  export = "cart-delivery-options-discounts-generate-run"

  [extensions.build]
  # JavaScript: the command can be empty; Shopify CLI builds with Javy
  command = ""
  path = "dist/function.wasm"

  # Rust:
  # command = "cargo build --target=wasm32-unknown-unknown --release"
  # path = "target/wasm32-unknown-unknown/release/my-discount.wasm"
  # watch = [ "src/**/*.rs" ]

  [extensions.ui]
  handle = "my-discount-ui"   # admin UI extension that configures the function
  enable_create = true
```

- Query variables: set `input_variables = { namespace = "$app:my-namespace", key = "my-key" }` on the `[[extensions.targeting]]` entry whose input query declares variables. The extension-level `[extensions.input.variables]` table is deprecated and cannot be combined with target-level `input_variables`.
- `[extensions.ui]` (`handle`) and `[extensions.ui.paths]` (`create`, `details`) are mutually exclusive.
- The function `handle` is what Admin API mutations reference (`functionHandle`); it stays the same across environments.

### Activate a discount function

The app needs the `write_discounts` access scope. Create the discount with the Admin API, passing the function handle and the discount classes it applies to:

```graphql
mutation {
  discountAutomaticAppCreate(
    automaticAppDiscount: {
      title: "Cart line, order, shipping discount"
      functionHandle: "my-discount"
      discountClasses: [PRODUCT, ORDER, SHIPPING]
      startsAt: "2026-12-01T00:00:00Z"
    }
  ) {
    automaticAppDiscount {
      discountId
    }
    userErrors {
      field
      message
    }
  }
}
```

The function should return operations only for the `discountClasses` configured on the discount.

## Testing

### Unit tests

- JavaScript / TypeScript: Vitest, calling the exported function with input JSON.
- Rust: `cargo test`, with `run_function_with_input` from the `shopify_function` crate.

```javascript
// src/cart_lines_discounts_generate_run.test.js
import {describe, it, expect} from "vitest";
import {DiscountClass} from "../generated/api";
import {cartLinesDiscountsGenerateRun} from "./cart_lines_discounts_generate_run";

describe("cartLinesDiscountsGenerateRun", () => {
  const baseInput = {
    cart: {
      lines: [
        {id: "gid://shopify/CartLine/0", cost: {subtotalAmount: {amount: 100}}},
      ],
    },
    discount: {discountClasses: []},
  };

  it("returns no operations when no discount class is present", () => {
    const result = cartLinesDiscountsGenerateRun(baseInput);
    expect(result.operations).toHaveLength(0);
  });

  it("returns a product discount for the PRODUCT class", () => {
    const result = cartLinesDiscountsGenerateRun({
      ...baseInput,
      discount: {discountClasses: [DiscountClass.Product]},
    });
    expect(result.operations).toHaveLength(1);
  });
});
```

### Local testing

```bash
# Run the Wasm module with sample input (measures it against the platform limits)
shopify app function run --input input.json --export cart-lines-discounts-generate-run

# Add --json for machine-readable output, --profile for a Speedscope profile
shopify app function run --input input.json --export cart-lines-discounts-generate-run --profile

# Replay an execution logged by `shopify app dev` (cannot replay a production run)
shopify app function replay

# Refresh the schema and types after changing api_version or the input query
shopify app function schema
shopify app function typegen     # JavaScript / TypeScript only

# Build and preview on a dev store; function runs and logs appear in the terminal
shopify app dev
```

All function runs are also logged in the Dev Dashboard. `shopify app logs --type function --function-handle <handle>` (Shopify CLI 5.2.0 or later) lists recent runs.

## Deployment

```bash
# Deploy function with app
shopify app deploy

# Functions are versioned with the app
# Each deploy creates a new app version
```

## Replacing retired Scripts

Scripts stopped running on June 30, 2026. There is nothing left to disable; any Script logic still needed must exist as a function in an app.

| What Scripts customized | Function API to use |
|-------------------------|---------------------|
| Discounts | Discount Function API (product, order and shipping discount classes) |
| Shipping and delivery options | Delivery Customization; Discount Function API for shipping discounts |
| Payment methods | Payment Customization |

Functions are written in Rust or JavaScript, compiled to Wasm, shipped inside an app with Shopify CLI and versioned with the app. Stores on any plan can use public apps that contain functions; custom apps with functions need Shopify Plus.

**Steps:**

1. List the behaviours the store relied on (from the old Script source, if a copy was kept)
2. Map each behaviour to a Function API (table above), or install a public app that already provides it
3. Write the function in Rust or JavaScript
4. Test with unit tests and `shopify app function run`
5. Deploy with `shopify app deploy` and activate the function (for discounts: create the discount with the function handle)
6. Verify in checkout on a dev store

## Performance Guidelines

- Stay under the instruction limit (11 million for carts up to 200 lines); measure locally with `shopify app function run`
- Rust compiles to smaller, faster Wasm than JavaScript; choose Rust for public apps, large carts or complex logic
- Keep the Rust release profile from the template (`lto = true`, `opt-level = "z"`, `strip = true`) and leave `wasm_opt` enabled
- Request only the fields you need: types are generated for every field in the input query, and unused fields grow the binary
- Keep JSON metafields that need deserialization small
- Select a costly input field once: every `metafield` or `hasAnyTag` selection is charged against the query cost of 30

## Best Practices

1. **Use Rust for production** - smaller binaries, fewer instructions
2. **Use JavaScript for prototyping** - faster iteration, but it reaches the instruction limit sooner
3. **Keep input queries minimal** - request only the fields you need
4. **Store configuration in metafields** - avoid hardcoded values
5. **Test edge cases** - empty carts, missing metafields, zero quantities
6. **Return operations only for the configured discount classes**
7. **Keep `api_version` current** - regenerate the schema and types after changing it
8. **Monitor execution** - function runs are logged in the Dev Dashboard

## Sources (verified 2026-12)

- <https://shopify.dev/docs/api/functions/latest> — API list and order, configuration, limits, availability, schema commands
- <https://shopify.dev/docs/api/functions/latest/discount> — Discount Function API targets, migration from the deprecated discount APIs, 25-function limit
- <https://shopify.dev/docs/apps/build/discounts/build-discount-function> — scaffold command, targets, activation, replay
- <https://github.com/Shopify/discounts-reference-app> (`examples/javascript/default`, `examples/rust/default`) — code and TOML shown above
- <https://shopify.dev/docs/apps/build/functions/programming-languages>, `/javascript-for-functions`, `/rust-for-functions` — languages, Javy, crate and CLI versions, binary size tips
- <https://shopify.dev/docs/apps/build/functions/test-debug-functions> and <https://shopify.dev/docs/api/shopify-cli/app/app-function-run> — local testing, flags
- <https://help.shopify.com/en/manual/checkout-settings/script-editor> — Scripts retired June 30, 2026

# features/feature-{name}.md

## Purpose

Map the system feature by feature: what each feature is, which problem it solves, and how features relate to each other (composition, inheritance, dependency).

This is a **critical harness**: it must always be created together with `architecture_rules`, `code_conventions`, `domain_invariants`, `operational_constraints`, and `forbidden_patterns`.

Feature docs are **never monolithic**. They always live inside a `features/` folder, one file per feature:

```
docs/harness/features/
  feature-auth.md
  feature-cart.md
  feature-checkout.md
```

- **Greenfield**: map as many features as possible during the harness-writing phase, before the design docs phase begins.
- **Brownfield**: map the new feature and how it will relate to the already existing project, usually one feature at a time.

## The 4 Mandatory Questions

These questions are the pillar of the feature file. Without them the file cannot be completed correctly. **The user must always be the one to answer them — the agent must never complement or invent the answers.**

Whenever a new feature is suggested — by the user or by the agent during the project — the agent must ask and record the answers to:

### 1 - How do you describe the feature?
### 2 - What problem does it objectively solve?
### 3 - What is the expected solution? Which trade-offs does it involve?
### 4 - What example or context do we have of the problem and the solution?

## Feature File Structure

Each `feature-{name}.md` follows this structure:

```markdown
## Feature: {Name}

### Depends on
- feature-{other} (why it depends on it)

### Description
[what the feature does, in user language — derived from question 1]

### Problem
[the problem it objectively solves — derived from question 2]

### Solution and trade-offs
[expected solution and its trade-offs — derived from question 3]

### Flow (given/when/then)
- Given [precondition]
- When [action]
- Then [expected outcome]

### Error cases (explicit, never left implicit)
- [failure] → [explicit expected behavior]

### Acceptance criteria (what proves it is done)
- [ ] Test: [observable behavior that proves the feature works]
- [ ] Test: [failure case that must not corrupt state]

### Example / context
[example or context of the problem and the solution — derived from question 4; code snippets welcome]

### Suggested Design Patterns (Gang of Four)
- [based on the 4 answers above, the agent lists which design patterns best fit this use case]
```

The "Acceptance criteria" block is what the AI turns into automated tests — it is the verification that does not require reviewing the diff line by line.

## Filled Example

Asking the 4 questions for a shopping cart:

1 - How do you describe this cart?

> Answer: the end user, having already chosen the products they want on the shopping pages, opens the cart, either through a direct link or through the redirect of the buy button of the chosen product. In the cart they review the chosen products and the total, apply discount coupons if they have any, and check the shipping cost when they are not entitled to free shipping.

2 - What problem does it objectively solve?

> Answer: The customer/end user needs a screen to review and agree with the amounts and products before moving on to the checkout page.

3 - What is the expected solution? Which trade-offs does it involve?

> Answer: Products selected for purchase are always added to the cart via fetch, and saved automatically in a temporary cart in the cookies when the user is not logged in, or in the database linked to that user when they have logged in or created an account. The fetch is atomic, and the connection always opens and closes when the operation runs. The two main trade-offs are the low cookie TTL for customers who are not logged in, and an imperceptible increase of a few ms in the time to save products and cart for the logged-in customer.

4 - What example of the applied solution do we have?

> Answer:

```typescript
export class DiscountStrategy {
  protected discount: number = 0;

  getDiscount(cart: ECommerceShoppingCart): number {
    return cart.getTotal()
  }
}
```

Context (`e-commerce-shopping-cart.ts`) — the cart calls the strategy:

```typescript
getTotalWithDiscount(): number {
  return this._discountStrategy.getDiscount(this);
}
set discount(discount: DiscountStrategy) {
  this._discountStrategy = discount;
}
```

Example of a resulting feature file (`docs/harness/features/feature-checkout.md`):

```markdown
## Feature: Checkout

### Depends on
- feature-auth (the user must be logged in)
- feature-cart

### Description
[what the feature does, in user language]

### Flow (given/when/then)
- Given a cart with items and a logged-in user
- When the user confirms the checkout
- Then it creates the order, debits the stock and sends the confirmation email

### Error cases (explicit, never left implicit)
- Insufficient stock → return error 409, do NOT create a partial order
- Payment declined → the order stays in status "pending_payment", not "cancelled"

### Acceptance criteria (what proves it is done)
- [ ] Test: checkout with stock available creates the order and debits the stock
- [ ] Test: checkout with insufficient stock changes nothing in the database
- [ ] Test: checkout without login returns 401

### Suggested Design Patterns (Gang of Four)
- [patterns that best fit this use case, derived from the 4 answers]
```

## Configuration

This is a critical, always-apply pattern. Each `feature-{name}.md` must be a plain-text mirror of that feature's implemented code.

**No new feature may be implemented without going through this step first.** Even if the user tries to skip it, instruct them through the chat on creating the file correctly first; only implement afterwards.

## Validation

All design docs used by the project mandatorily derive from this features harness.

## Agent Rules

- Never fill the 4 answers on the user's behalf; a feature without user answers stays pending, not fabricated.
- Never consolidate multiple features into a single file.
- Keep dependency references (`Depends on`) pointing to existing `feature-{name}.md` files.
- A feature file written from the earlier Portuguese version of this template keeps its section names and stays valid: read each section by its equivalent above and never rename its headings. New files use the English names.
- When the feature's code changes, this file must be updated first (docs → code).

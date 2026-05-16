# 04 — Microservices Architecture

This lecture is where students learn the conceptual model. We do not write code today; we draw boxes and arrows and argue about them.

## What is a microservice, really

A microservice is a unit of independent change. The boundary that matters is not "small" or "fits in one developer's head" — the boundary that matters is "can be deployed without coordinating with another team." That is the entire definition. Everything else (size, language, database) follows from that one property.

If your two services have to be deployed together every time, they are not two services. They are one service split in half.

## The four boundaries

The four services in our system map to four customer-visible concepts:

`auth-service` is the **identity** boundary. Anything that involves "who is the user" lives here. Passwords, JWTs, profile data. This boundary is sharp because nobody else needs to know how passwords are stored.

`product-service` is the **catalog** boundary. Anything that describes what you can buy lives here — products, categories, prices, stock. The boundary is sharp because catalog data has a very different lifecycle from order data: catalog is updated by merchandisers, orders are created by customers.

`order-service` is the **purchasing** boundary. Cart and order live here. The boundary is sharper than students often realize: an order is **immutable** after it is placed. A product can change its price, but a placed order keeps the price at the time of purchase. That's why order-service stores `unit_price_cents` in each `order_items` row — it cannot just reference the product table because the product's price might change later.

`notification-service` is the **outbound communication** boundary. Email, SMS, push. The boundary is sharp because notifications are asynchronous by nature — the user does not wait for an email to arrive before they get a 201 response.

## Synchronous vs asynchronous communication

When `order-service` needs the current price of a product, it makes a synchronous HTTP call to `product-service`. The user is waiting on the response, so the call must complete fast or fail. We give it a 3-second timeout. If product-service is down, checkout fails. That is OK.

When `order-service` has confirmed an order and needs to send an email, it does not call notification-service synchronously. It publishes an event to SQS and returns 201 to the user. The notification might be sent in 100ms or in 5 seconds — the user does not care, the email will arrive when it arrives. Critically, if notification-service is down for an hour, orders still succeed and the emails queue up until it comes back.

The rule for choosing sync vs async: **does the user have to wait for the answer?** If yes, sync. If no, async. Notifications are the classic async case. Audit logging, analytics events, search index updates, cache invalidations — all classic async.

## The cost of microservices

A monolith failing in one place fails entirely. A microservice system can fail in nine partial ways. So you need:

A way to **trace** a request across services (correlation IDs in headers, OpenTelemetry, distributed tracing).

A way to **retry** transient failures (network blip → backoff and retry).

A way to **time out** failing dependencies fast (axios timeout, don't let one slow service hang the whole request).

A way to **degrade gracefully** when a non-critical service is down (cart page should render even if the notifications inbox is unreachable).

We will see all four patterns in the code. Look for `proxy_read_timeout` in nginx, `timeout` in the axios client, the try/catch around `eventBus.publish` in checkout.

## Service-to-service authentication

How does `order-service` know that the call to `product-service`'s `/inventory/reserve` is legitimate? Three options:

**Network-only**: rely on the fact that the inventory endpoints are only reachable from inside the VPC. This is what we do in this project. Security groups block the public internet from reaching `/inventory/*`. This is fine for a small team.

**API key**: each service has a static key it sends in a header. Simple, but rotation is painful.

**mTLS**: each service presents a TLS certificate proving its identity. Most robust, most operational overhead. AWS has Service Connect / App Mesh to help.

For our system we explicitly chose network-only because the operational simplicity is worth more than the marginal security improvement. This decision is recorded in an ADR — if the security posture of the company changes later, you re-open the ADR.

## Data ownership

Each service owns its data. No service reads another service's database directly. If `order-service` needs a product name, it calls `product-service` over HTTP. It does not `SELECT name FROM products` from its own connection because **`products` is not its table**.

We bend this rule slightly: we use one Postgres instance with multiple schemas, not one Postgres per service. The schemas are isolated logically — service A has no DB user that can read service B's tables. We accept this trade-off because operating four databases in a teaching project is overkill. In a real production system at scale, separate databases would be appropriate.

## Versioning service APIs

Eventually a service's API needs to change in a backwards-incompatible way. The usual answers:

**Path versioning**: `/v1/products`, `/v2/products`. Easy to understand, ugly.

**Header versioning**: `Accept: application/vnd.shop.v2+json`. Cleaner URLs, but harder to test in a browser.

**Don't version, never break**: only add fields, never remove or repurpose. This is what most real systems end up doing.

For this teaching project we use "don't version, never break." It's a good discipline to learn. We will add a v1 path prefix later when we need it.

## What students should leave with

A clear mental model of which service owns which data, why sync vs async matters, and the cost of breaking one service into many. They should be able to draw the four boxes and the arrows between them from memory.

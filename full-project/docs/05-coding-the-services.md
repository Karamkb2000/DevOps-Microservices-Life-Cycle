# 05 — Coding the Services

This is the longest single lecture in the series because we walk through real code. We do not write the code from scratch in class — students have the working code in the repo. We read it, explain why each piece looks the way it does, and have students modify small pieces.

## Anatomy of a service

Each service has the same shape:

```
services/<name>/
├── src/
│   ├── index.js                bootstrap (signal handling, port binding)
│   ├── app.js                  Express setup, middleware order, route mounting
│   ├── logger.js               pino logger with service name baked in
│   ├── db/
│   │   ├── pool.js             pg connection pool
│   │   └── migrate.js          idempotent schema migrations
│   ├── middleware/
│   │   ├── errorHandler.js     translates thrown errors to JSON responses
│   │   └── authRequired.js     JWT verification
│   ├── routes/
│   │   ├── health.js           liveness + readiness
│   │   └── <feature>.js        one file per feature area
│   └── clients/                HTTP clients for other services (if applicable)
├── tests/
├── Dockerfile
├── .dockerignore
├── .env.example
└── package.json
```

The same shape across all four services is intentional. Once a student understands one service, they understand all of them. Different teams in real companies impose this kind of convention to reduce context-switching cost.

## index.js — the bootstrap

The file is tiny on purpose. It loads env vars, runs migrations, starts the HTTP server, and installs a SIGTERM handler. That's it. Putting any business logic here is a smell.

The signal handler is non-negotiable. When AWS pulls an EC2 instance out of an ASG for replacement, it sends SIGTERM. The service has 30 seconds (by default) to finish in-flight requests and exit cleanly. Without a SIGTERM handler, in-flight requests get killed, users see 502s, and pagers go off. With the handler, the server stops accepting new connections, lets existing ones drain, and exits. Zero-downtime deploys depend on this.

## app.js — middleware order matters

Middleware runs in the order it's `app.use()`d. Get it wrong and you have security bugs.

The order we use, with reasons:

1. `helmet()` — sets security headers. Must come before any route handler.
2. `cors()` — CORS preflight handling. Must come before routes so OPTIONS requests get answered correctly.
3. `express.json()` — body parsing. Must come before any route that reads `req.body`.
4. `pino-http` — request logging. Logs the start and end of every request. Putting it after body parsing means the parsed body could be logged (we don't log bodies, but the option is there).
5. The routes.
6. The 404 handler. Matches anything no route claimed.
7. The error handler. Last middleware. Catches anything thrown in a route.

Mounting routes under prefixes (`app.use('/auth', authRoutes)`) is more readable than wiring every route at the top level. It also makes nginx path-routing easier.

## logger.js — structured logs from day one

Pino emits JSON. Each log line is a JSON object with timestamp, level, service name, request id, and message. CloudWatch Logs Insights can query JSON natively (`fields @timestamp, msg | filter level = "error"`), so a structured log is worth ten times an unstructured one once you're in production.

Notice we set `base: { service: '...' }` per service. Every log line carries the service name without us having to remember. That's the kind of small detail that pays off when you're searching logs across four services in an incident.

## db/pool.js — one pool per process

We use `pg`'s built-in connection pool. Each Node process holds up to `DB_POOL_MAX` connections to RDS. Why pooling: opening a Postgres connection is expensive (handshake, auth, role setup). Reusing connections is free.

Pool sizing is a trap. If each of four services has 10 pool connections, and we run four EC2 instances each running one container per service, that's 4 services × 10 pool × 4 instances = 160 connections — and RDS's max_connections on a `db.t3.small` is around 80. You will hit "too many connections" in production if you don't think about this. The fix is either smaller pools, fewer services per instance, a connection proxy like RDS Proxy, or PgBouncer in front of RDS.

## db/migrate.js — idempotent and embedded

In a real project you'd use a tool like Flyway, Liquibase, or node-pg-migrate. We hand-roll migrations so students see what's happening. Each migration is wrapped so re-running is safe (`IF NOT EXISTS`, `ON CONFLICT DO NOTHING`). We track applied migrations in a `schema_migrations` table.

We run migrations **on service boot** in this teaching project. In production, the standard pattern is to run migrations as a separate step in CI/CD before the new service version starts, so that two service instances do not race to apply the same migration. We accept the simplification because explaining it once is faster than debugging the race condition in class.

## routes/health.js — two endpoints, not one

There is a real difference between **liveness** and **readiness** and getting it wrong causes downtime.

`/health/live` answers "is the process running?" If it returns non-200, the orchestrator (ALB target group, Kubernetes liveness probe) restarts the container. It must not touch external dependencies. If postgres is down, our process is still alive, we just can't serve traffic — restarting won't help.

`/health/ready` answers "can I serve traffic right now?" If it returns non-200, the orchestrator stops routing traffic to this instance but does **not** restart it. It touches the database because that's the dependency we need.

Use ALB target groups against `/health/ready`. Use Kubernetes liveness probes against `/health/live`. This split is what lets you gracefully degrade when RDS hiccups instead of cascading restarts.

## routes/auth.js — JWT details

We sign tokens with HS256 (HMAC + SHA-256, symmetric key). In a multi-team setup with many independent services, RS256 (asymmetric) is better because services can verify without holding the signing key. For our four-service teaching project, HS256 is enough.

The token TTL is 24 hours. Refresh tokens are out of scope. In a real production app you'd ship a refresh flow (short access token + long refresh token), and we discuss it in class but don't implement it.

The password hashing function is bcrypt with cost factor 10. Cost factor 10 is the modern minimum. Going higher (12, 13) makes login slower and brute-force harder. Choose based on your performance budget.

## routes/orders.js — the longest route in the project

The checkout endpoint is worth reading line by line. It coordinates three services (auth → order → product), updates two tables, publishes one event, and rolls back if anything fails. The pattern of "reserve inventory before persisting order" is deliberate — if we persisted first and the reservation failed, we'd have orphan orders in the database.

There is one race condition we explicitly accept: between the price lookup and the reservation, the product's price could change. We accept this because it would only matter for the rare case of a price change mid-checkout. A real e-commerce system would either (a) lock the row, (b) use optimistic concurrency, or (c) include a `price_at_checkout` field in the request and reject if it diverges. Worth mentioning in lecture.

## Testing

Each service ships with basic unit tests using Jest and supertest. The tests use a mocked `pg` pool so they run in milliseconds without a real database. This is fine for unit tests; in lecture 7 we will add integration tests that use a real Postgres.

Run all tests across all services with the CI workflow, or per-service with `cd services/auth-service && npm test`.

## Exercises for students

Add a `/auth/forgot-password` endpoint that publishes a `password.reset.requested` event. Wire a handler in notification-service.

Add a `/products` `PUT` endpoint to update a product (admin only). Make sure it doesn't change the SKU.

Add unit tests for `/cart` add / remove flows.

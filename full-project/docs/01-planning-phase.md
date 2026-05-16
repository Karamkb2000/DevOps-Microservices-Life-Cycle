# 01 — Planning Phase

Before we touch code or AWS, we make decisions. The bad version of DevOps work is when an engineer opens the AWS console and starts clicking buttons. The good version is when an engineer sits with a document like this and makes the structural choices on paper first, where mistakes are cheap.

## Requirements

We are building a customer-facing e-commerce site. The functional requirements are familiar: users can register and log in, browse products by category, search products by name, add items to a cart, check out with a shipping address, view their order history, and receive an email confirmation when an order is placed.

The non-functional requirements are the interesting part because they drive every infrastructure decision. We want the system to be available even if one AWS availability zone fails, so we will run across at least two AZs. We want to scale horizontally under load, so the application servers must be stateless. We want to handle a few hundred concurrent users on day one but be able to grow to a few thousand without re-architecting. We want sub-second response times for product browsing. We want the cost in the staging environment to stay under twenty dollars per month and in production under two hundred.

## Why microservices, and why four of them

The textbook answer for "why microservices" is independent scaling, independent deployment, technology heterogeneity, and team autonomy. The honest answer for a teaching project is: we want students to learn the patterns that real companies use. Microservices are how real e-commerce companies build. If we built a monolith, students would learn a lot less about distributed systems.

Four services is the smallest number that still forces interesting design problems. Three services would let us hand-wave away service-to-service communication. Five or more would dilute attention. With four we get:

The `auth-service` owns identity. It is the only service that knows about password hashes. If a different service needs to verify a JWT, it either calls `/auth/verify` or it gets the JWT secret out of band. This is the cleanest boundary in the system.

The `product-service` owns the catalog. It is the source of truth for what items exist, what they cost right now, and how many are in stock. Inventory operations (reserve, commit, release) live here because they touch the same data as price lookups.

The `order-service` owns the customer's purchasing flow — the cart and the order. It calls product-service for prices and stock, and emits an event when an order is placed. It does not own anything related to users or products; it only owns the order itself.

The `notification-service` owns outbound communication. It is event-driven — it consumes events from SQS and produces emails. We keep it separate because notifications are a different shape of work (async, fire-and-forget, slow) from the synchronous request/response in the other services.

## Why Node.js + Express + PostgreSQL

Node.js wins on developer iteration speed. We are teaching DevOps, not language-design philosophy, so we want students spending time on the deployment pipeline, not on Java build tooling. Express is the most boring possible HTTP framework, which is exactly what you want when the framework is not the lesson.

PostgreSQL wins because it is the right default. It has strong consistency, mature operational tooling, RDS supports it well, and it can do everything we need without us reaching for a second data store. We use a single RDS instance with separate schemas per service. The "database per service" purist position says each service should have its own database; in production for a real company we would probably do that. For this teaching project the operational cost (four RDS instances instead of one, four sets of backups, four sets of monitoring) is not worth the architectural purity. We will discuss this trade-off explicitly in lecture 4.

We picked these technologies after rejecting alternatives. Java + Spring Boot is the industry default for enterprise microservices but the build times kill teaching pace. Python + FastAPI is lovely but our students' next jobs are more likely to involve Node. Go is excellent for systems work but adds a language learning curve. Mixed stacks (one service Java, one Python) better simulate real companies but multiply the cognitive load. We chose Node + Express because the trade-off favors learning velocity.

## Repository strategy: monorepo, not polyrepo

We could put each service in its own git repo (polyrepo) or all services in one repo (monorepo). Monorepo wins for this project. The reasons: easier for students to clone everything in one go; CI workflows can run across all services on a single PR; shared changes (e.g., adding a logging field everywhere) are one commit instead of four; less friction for a single team owning all four services. In a real company with multiple teams, polyrepo or hybrid (a few repos grouped by domain) may make more sense. We will discuss this at length in lecture 2.

## Branching strategy: trunk-based with short-lived feature branches

We use `main` as the always-deployable branch. Feature work happens in branches that live for hours or a few days, not weeks. Merges back to main go through pull requests with at least one review. Long-lived branches like `develop`, release branches, or hotfix branches are explicitly avoided — they sound disciplined but they accumulate merge debt that costs more than they save. The decision is recorded in `docs/ADR-001-branching.md` for future engineers.

## Architecture Decision Records (ADRs)

ADRs are short documents that capture **a single architectural decision** and **the reasons behind it**. The format is: title, status, context, decision, consequences. They live next to the code and travel with the project. When a future engineer asks "why did we use PostgreSQL?" the answer is in `ADR-002-postgresql.md` instead of in someone's memory.

This project ships with these ADRs:

- ADR-001 — Trunk-based branching with short-lived feature branches
- ADR-002 — PostgreSQL as the system of record
- ADR-003 — Shared RDS instance with per-service schemas (not database-per-service)
- ADR-004 — Synchronous REST between services, async via SQS for events
- ADR-005 — JWT for auth, with auth-service as the only issuer
- ADR-006 — Trunk-based CI/CD with ASG instance refresh for rollouts

Students will write the seventh ADR themselves in lecture 13 ("the Terraform migration") and we will use that exercise to teach how to write good ADRs.

## What we are not building

Equally important: we are not building a payment integration (Stripe etc.), we are not building product reviews, we are not building search beyond simple ILIKE, we are not building recommendations, we are not building a mobile app. The shortlist of what we are not building is the most underrated planning artifact in software. It is what keeps the scope honest.

## Deliverables of this phase

By the end of this lecture, students should have:

A one-page architecture sketch showing the four services, the database, the event bus, and the request flow for a checkout. A list of the five most important ADRs and a paragraph for each. A repository created on GitHub with a README and a `docs/` folder. An empty `.gitignore`. They should not have written a single line of application code yet — that comes next lecture.

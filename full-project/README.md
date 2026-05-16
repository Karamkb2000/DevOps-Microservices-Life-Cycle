# Ecommerce Microservices — Full Reference Project

This is the **complete, working reference implementation** for the DevOps lecture series. Every file you need to teach the project end-to-end lives here. Use this as the "what the finished project looks like" companion to the `starter-project/` folder where students fill in the gaps live in class.

## What you have

```
full-project/
├── docs/                              25 lecture documents (the teaching guide)
├── services/
│   ├── auth-service/                  Node.js + Express + JWT + bcrypt + Postgres
│   ├── product-service/               Catalog, categories, inventory
│   ├── order-service/                 Cart, checkout, calls product-service
│   └── notification-service/          Consumes order events, sends emails via SES
├── frontend/                          React + Vite + Tailwind SPA
├── nginx/                             Reverse proxy (path-based routing)
├── infrastructure/
│   ├── aws-console-guides/            Step-by-step console walkthroughs
│   ├── scripts/                       Build / push / deploy / migrate bash
│   ├── diagrams/                      Mermaid diagrams
│   ├── terraform/                     Phase 9 placeholder
│   └── kubernetes/                    Phase 10 placeholder
├── .github/workflows/                 CI, CD, security
├── docker-compose.yml                 Local dev — runs the whole stack
└── README.md                          This file
```

## Quickstart (local)

```bash
cp services/auth-service/.env.example services/auth-service/.env
cp services/product-service/.env.example services/product-service/.env
cp services/order-service/.env.example services/order-service/.env
cp services/notification-service/.env.example services/notification-service/.env
cp frontend/.env.example frontend/.env

docker compose up --build
```

Then open http://localhost:8080 — nginx routes the SPA and APIs from a single port.

## Where to read first

For students, the docs are numbered in lecture order. Open `docs/00-project-overview.md` and proceed in sequence.

For instructors, read `docs/00-project-overview.md` and `docs/10-aws-networking-vpc.md` first — those are the two documents that shape how the rest of the series flows.

## Reference repositories that informed this project

The architecture and code style of this project were informed by reviewing several open-source e-commerce microservice repos. None are direct copies — students should be encouraged to look at these as additional reading after our lectures.

- [nicholas-gcc/nodejs-ecommerce-microservice](https://github.com/nicholas-gcc/nodejs-ecommerce-microservice) — Clean Architecture + RabbitMQ
- [tkssharma/e-CommerseHub](https://github.com/tkssharma/e-CommerseHub) — TypeScript + JWT + payments
- [dappsar/ecommerce-micro-service-nodejs](https://github.com/dappsar/ecommerce-micro-service-nodejs) — practical microservices example
- [ondiekelijah/E-commerce-Microservice](https://github.com/ondiekelijah/E-commerce-Microservice) — RabbitMQ messaging

## Differences from the `starter-project/`

The starter project is **the same code** but with the AWS layer, CI/CD, and several docs intentionally left incomplete so the class can build them together. See `../starter-project/README.md` for the list of "you finish this" markers.

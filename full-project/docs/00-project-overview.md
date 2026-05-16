# 00 — Project Overview

## What we are building

An e-commerce platform — small enough to teach in a semester, large enough to look like a real production system. The application sells products; users can register, browse a catalog, add to a cart, check out, and receive an email confirmation. Under the hood it is split into four independent microservices plus a single-page React frontend.

Why e-commerce? Because every student has shopped online, so every feature we build maps to a behavior the student has personally experienced. When we say "the order service publishes an `order.created` event," they already know what an order confirmation email is, so the concept lands faster.

## What "DevOps lifecycle" actually means here

Most beginner courses teach DevOps as "Docker + GitHub Actions + maybe Kubernetes." That is not DevOps. DevOps is the entire path a change takes from a developer's idea to a paying customer using that change in production. Our course walks every stage of that path:

The first stage is **Planning**. Before any code is written, we make architecture decisions — how many services, what languages, how data flows, what fails when one piece breaks. We will produce ADRs (architecture decision records) so future engineers can understand why the system is the way it is.

The second stage is **Development**. We write the four backend services and the frontend SPA. Students see real code, not toy examples. They see input validation, structured logging, graceful shutdown, JWT auth, database migrations — the things that separate a coding exercise from a service that runs in production.

The third stage is **Continuous Integration**. Every git push triggers GitHub Actions to lint, run unit tests, run integration tests, and build Docker images. Students see why CI matters by deliberately introducing failures.

The fourth stage is **Testing**. We cover unit, integration, contract, and end-to-end tests. We discuss what to test, what not to test, and the trade-off between coverage and speed.

The fifth stage is **Infrastructure provisioning**. This is the big one. We build the AWS environment by hand in the console — VPC, subnets, route tables, security groups, NACLs, IAM, RDS, S3, EFS, EC2, AMIs, Auto Scaling, ALB, CloudFront, SQS, SES. Every resource gets the full treatment: what it is, why we chose it, what the alternatives are, what it costs.

The sixth stage is **Continuous Delivery / Deployment**. Once the infrastructure exists, we wire CI/CD to deploy new image versions automatically. We cover blue/green, rolling, instance refresh, database migration strategies, and rollback.

The seventh stage is **Monitoring and Logging**. CloudWatch dashboards, structured logs, metric filters, alarms wired to SNS to an email channel. Students learn the difference between metrics, logs, traces, and how to actually use each one when production is on fire.

The eighth stage is **Operations and Maintenance**. The thing nobody talks about: backups, restores, secret rotation, AMI patching, cost optimization, incident response, postmortems. This is the stage that separates a graduate from a real engineer.

The ninth and tenth stages — **Terraform** and **Kubernetes** — come later, after the AWS console phase is complete. Those are roadmap documents at this point; we will execute them in follow-on lectures.

## The architecture in one paragraph

Four Node.js + Express microservices live in private subnets behind an Application Load Balancer. They share a PostgreSQL database in RDS (with separate schemas per service — we will discuss the "database per service" trade-off at length in lecture 4). The React SPA is served as static files from S3 through CloudFront. Asynchronous communication between order-service and notification-service runs over SQS. Email goes out through SES. CloudWatch captures every log and emits alarms when something looks wrong. All resources live in a custom VPC with proper public/private/data tier separation, designed to survive an availability zone outage.

## What students will be able to do by the end

They will be able to take a green-field business requirement, design the AWS architecture for it, write the application code, containerize it, build a CI/CD pipeline, deploy it, monitor it, and explain every architectural decision they made to a senior engineer or hiring manager. That is the standard.

## How to use these documents

Read them in order. Each document is roughly one lecture. The numbered prefixes are sequence markers — students should not skip ahead because each document assumes you have built the thing in the previous document.

Code that lives in the repo and is referenced by a doc has its path written like `services/auth-service/src/routes/auth.js` so you can open the file alongside the explanation.

When a document says "do this in the AWS console," that means: go to the console, click through the screens, and observe what happens. Then read the explanation that follows in the doc. The doc tells you the why; the console gives you the how.

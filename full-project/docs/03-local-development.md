# 03 — Local Development

Before we deploy anything to AWS, the entire stack must run on a student's laptop with one command. Local dev is where students will spend ninety percent of their time, so it has to feel good.

## Prerequisites

Each student needs:

Node.js 20 LTS. Install via `nvm` so they can switch versions per project. Docker Desktop. The free version is fine; we will not need Docker enterprise features. Git. A code editor — we recommend VS Code with the Docker, ESLint, and Prettier extensions installed. AWS CLI v2, configured later when we get to AWS. A POSIX shell — built-in on Mac and Linux, WSL2 on Windows. PowerShell will mostly work but causes friction.

## The "one command" rule

The project is structured so that

```bash
docker compose up --build
```

brings up the entire stack. Postgres starts. Each microservice starts and runs its migrations. The frontend builds. Nginx fronts everything on port 8080. Open `http://localhost:8080` and you have a working app.

This rule sounds simple but it is the single most important affordance the project provides. Make a student wait fifteen minutes to get the app running and they will never iterate. Make it one command and they will iterate constantly.

## What docker compose actually does

Walk through `docker-compose.yml` line by line in lecture. The students should understand each piece:

- `services:` is the list of containers we want running. Each one is independent.
- `image:` vs `build:` — image pulls a pre-built image, build builds from a local Dockerfile. We use `build:` so changes to source code rebuild the image.
- `depends_on:` controls startup order. Crucially, "depends" does not mean "wait for the dependency to be ready", it means "wait for the dependency container to start." For real readiness, use `condition: service_healthy` plus a `healthcheck` on the target.
- `networks:` we put everything on a `backplane` user-defined bridge network. Each container resolves the others by name — `postgres`, `auth-service`, etc. This is Docker's DNS for compose.
- `volumes:` `postgres_data` is a named volume so the database persists across `docker compose down`. Source code is bind-mounted in dev so edits hot-reload (we will add that next).
- `env_file:` pulls environment variables from `.env.example` files. We use `.example` files in version control and copy them to `.env` locally — secrets never get committed.

## Environment variables and the twelve-factor rule

The twelve-factor app methodology says: configuration belongs in environment variables, not in code. We follow this religiously. Every service has a `.env.example` that documents every variable it reads. The local `.env` overrides the example. In production, env vars come from EC2 user-data or Parameter Store or Secrets Manager — never from a file in the AMI.

Why this matters: the same Docker image runs in dev, staging, and prod. The only thing that changes is the environment. That property is what makes deployments boring.

## Hot reload for development

For a tight feedback loop, mount source files into the container and use `nodemon`. The pattern (already in the npm scripts) is `npm run dev` which runs `nodemon src/index.js`. To enable bind-mounts, add a `volumes:` entry to each service in compose:

```yaml
volumes:
  - ./services/auth-service/src:/app/src
```

We do not enable this by default in `docker-compose.yml` because it can be confusing when changes don't appear due to a missed mount. Show students how to add it for one service, then let them add it to the others as practice.

## Connecting to the database

Postgres exposes port 5432 to the host so you can use `psql`, DBeaver, or any other client:

```bash
psql -h localhost -U ecommerce -d ecommerce
# password: devpassword
```

In lecture, run `\dt` to list tables, `\d users` to inspect a schema, and `SELECT * FROM users LIMIT 5` to verify the seed data made it in. Students should not be afraid of the database. Show them it is just a database.

## Resetting

```bash
docker compose down -v
```

Stops everything and deletes volumes. The next `docker compose up` will rebuild the database from scratch and re-run all migrations and seeds. This is your "reset to a known good state" button and students should use it shamelessly when something seems weird.

## Inspecting logs

```bash
docker compose logs -f auth-service
```

Tails the logs of a single service. Pino prints JSON in production but the pretty-printer kicks in for dev so the logs are readable.

## Debugging tips for students

If the SPA loads but API calls fail with 502: nginx upstream is down. Check `docker compose logs nginx` and the upstream service.

If a service starts but immediately crashes: run `docker compose up auth-service` (without the `-d`) to see the crash logs inline.

If migrations fail with "relation does not exist": you probably ran the service before postgres was ready. `docker compose down -v && docker compose up` resets cleanly.

If port 8080 is already taken on the host: change the `ports:` mapping in compose, or `lsof -i :8080` to find the offender.

## What students should produce

By the end of this lecture, every student should have the stack running locally, have registered a user through the SPA, browsed the seeded products, added something to a cart, and successfully checked out. If a student cannot do that loop, do not let them proceed to AWS yet — they will be lost. Pair them with someone who can debug their environment.

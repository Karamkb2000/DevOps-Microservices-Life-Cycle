# 06 — Containerization with Docker

Containers are the unit of deployment for the rest of this course. Whether we run on EC2, ECS, EKS, or Fargate, we ship containers. Understanding why containers are the right abstraction and how to build small, secure, reproducible images is the foundation for everything that follows.

## Why containers, not VMs, not bare metal

A virtual machine boots an entire kernel. It is heavy. It takes minutes. It boxes you into one Linux distro per VM. A container shares the host kernel but isolates everything else — filesystem, processes, network. It boots in milliseconds. You can run dozens on a single instance.

For a microservice that takes 100 ms to start and serves a few thousand requests per second, the container abstraction is the right size. We avoid the VM overhead per service while still getting strong isolation.

Containers also encode the **runtime environment** alongside the code. A container that runs on your laptop also runs on staging, also runs on prod. The "but it works on my machine" problem dissolves because the machine is in the container.

## Anatomy of our Dockerfiles

Each service uses a multi-stage build. The first stage installs npm dependencies. The second stage copies just what's needed for runtime into a fresh image. The point: the final image contains no build tools, no dev dependencies, no source maps. Smaller image, smaller attack surface, faster pulls.

```dockerfile
FROM node:20-alpine AS deps
WORKDIR /app
COPY package*.json ./
RUN npm ci --omit=dev

FROM node:20-alpine AS runtime
WORKDIR /app
USER node
ENV NODE_ENV=production
COPY --chown=node:node --from=deps /app/node_modules ./node_modules
COPY --chown=node:node . .
EXPOSE 3001
CMD ["node", "src/index.js"]
```

A few things to point out in lecture:

`node:20-alpine` — Alpine is a tiny Linux distro. Image size around 50 MB instead of 1 GB for `node:20`. The trade-off is that some native modules need extra work to compile against Alpine's musl libc. Our services don't use any, so Alpine is free win.

`npm ci`, not `npm install` — `npm ci` is for CI/build environments. It installs the exact versions from `package-lock.json` and errors if the lockfile doesn't match. Reproducible builds.

`--omit=dev` — skip dev dependencies. Jest doesn't belong in the production image.

`USER node` — the official Node image ships with a non-root `node` user. Running as non-root means a compromised process can't write to the rest of the filesystem. Defense in depth.

`COPY --chown=node:node` — files copied into the image need to be readable by the non-root user.

`CMD ["node", "src/index.js"]` — exec form, not shell form. Exec form makes the Node process PID 1, so it receives signals directly. Shell form (`CMD node src/index.js`) puts `sh` at PID 1, which doesn't forward SIGTERM. Without proper signal handling, your graceful shutdown does nothing.

## The .dockerignore file

```
node_modules
.env
.env.*
coverage
.git
tests
*.md
```

This prevents your local `node_modules` from being copied into the image (we install fresh inside the build). It prevents secrets from being baked into images. It keeps git history out of the image. It keeps tests and docs out — they're not needed at runtime.

The size impact is real. Without `.dockerignore`, a typical Node project image grows by 200-400 MB.

## Image tagging strategy

We use three tags per image, applied at build time:

`<git-sha>` — the immutable, definitive identifier. Every commit gets its own image. You can deploy a specific SHA forever.

`<environment>-latest` (e.g. `staging-latest`) — moves as new versions deploy. Convenient for "give me whatever's running in staging."

`<semantic-version>` (e.g. `v0.2.0`) — applied only on tagged releases.

Never deploy `latest` to production. `latest` is a moving target and breaks rollbacks.

## Layer caching

Dockerfile layers cache from top to bottom. The moment a layer changes, every subsequent layer rebuilds. This is why we copy `package*.json` and run `npm ci` **before** copying source code: dependency changes are rare, source changes are constant. By doing `npm ci` in its own layer, we cache it across most builds.

A common mistake is to `COPY . .` first, then `npm install`. That makes every source change invalidate the npm install layer and rebuilds it every time. With our ordering, a typical build is a few seconds instead of a few minutes.

## Image security scanning

ECR can scan images for known vulnerabilities on push (we enable this in the `01-create-ecr-repos.sh` script with `scanOnPush=true`). In CI, Trivy gives us another opinion — it scans not just OS packages but also language-level dependencies. See `.github/workflows/security.yml`.

The output is noisy at first. The discipline is to focus on `CRITICAL` and `HIGH` severity issues with known fixes, ignore the rest until you have time, and triage in a weekly review.

## Building locally vs in CI

Locally: `docker build -t auth-service:dev services/auth-service`. Use this when you're iterating.

In CI: use `docker/build-push-action@v6` with GitHub Actions cache. The cache is shared across CI runs and dramatically speeds up rebuilds.

In CI/CD production builds: build once, push to ECR, deploy that same image to staging then prod. The same SHA goes through every environment. Never build separately for prod.

## Running the image standalone (without compose)

```bash
docker run --rm -p 3001:3001 \
  -e DB_HOST=host.docker.internal \
  -e JWT_SECRET=test \
  auth-service:dev
```

Useful for debugging — strips compose out of the equation. `host.docker.internal` is the Docker DNS name for the host machine.

## Pushing to ECR

```bash
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin <account>.dkr.ecr.us-east-1.amazonaws.com
docker tag auth-service:dev <account>.dkr.ecr.us-east-1.amazonaws.com/ecommerce-auth-service:abc123
docker push <account>.dkr.ecr.us-east-1.amazonaws.com/ecommerce-auth-service:abc123
```

The `infrastructure/scripts/02-build-and-push.sh` script wraps all six images and runs them in sequence.

## What to look for in the running container

`docker exec -it ecom-auth sh` — open a shell inside the running container. Useful for debugging. Notice you're running as `node`, not root.

`docker stats` — live CPU/memory usage per container.

`docker compose logs -f auth-service` — tail logs.

These commands should become second nature for students. They are the same commands that will work against ECS Exec or `kubectl exec` later.

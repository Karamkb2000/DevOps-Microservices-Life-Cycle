# 08 — Continuous Integration with GitHub Actions

CI is the muscle that catches mistakes before they reach production. Without CI, your team's "quality bar" is whatever a tired developer happened to check on a Friday afternoon. With CI, it is whatever your YAML says.

## What CI must do, at minimum

Every push and every PR should: install dependencies, lint, run unit tests, build the Docker image. If any of those fail, the PR cannot merge. This is a hard line — disabling CI checks "just this once" is how production breaks.

What CI should also do: build images with caching so repeat builds are fast; run integration tests against a real database; scan for known vulnerabilities; report coverage trends.

## Workflow files

GitHub Actions reads YAML files from `.github/workflows/`. We ship three:

`ci.yml` — runs on every push and PR. Tests, lints, builds. Required to pass before merge.

`cd.yml` — runs only on push to `main`. Builds images, pushes them to ECR, triggers a deploy. We will configure this in lecture 15.

`security.yml` — runs on PRs and on a weekly schedule. Vulnerability scanning.

## Reading the ci.yml file

Open `.github/workflows/ci.yml` and walk through it in lecture.

`on: push: branches: [main, develop]` — triggers. The PR trigger `on: pull_request` runs on every PR opened against main.

`jobs:` — independent units of work. They run in parallel by default. We have three jobs: `test`, `frontend`, `docker-build`. The `docker-build` job has `needs: [test, frontend]`, so it only runs after the test jobs finish.

`strategy: matrix:` — runs the same job multiple times with different parameter values. We use it to run tests for each of the four services in parallel. If one service's tests fail, the others still run (`fail-fast: false`).

`actions/setup-node@v4` with `cache: 'npm'` — caches `node_modules` across runs based on `package-lock.json`. First run takes 30s to install; subsequent runs take 3s.

`docker/build-push-action@v6` with `cache-from: type=gha` and `cache-to: type=gha,mode=max` — caches Docker layers in GitHub's cache backend. Big speedup for image builds.

## Secrets vs variables

In GitHub repo settings → Security → Secrets and variables → Actions, there are two tabs.

**Variables** are non-sensitive values used by workflows. We store `ECR_REGISTRY` and `AWS_DEPLOY_ROLE_ARN` here.

**Secrets** are sensitive values that are masked in logs. AWS access keys go here — except we won't have any, because we use OIDC (see next section).

## OIDC: why we don't ship AWS access keys

The old way: create an IAM user, give it permissions, generate an access key, paste the access key into GitHub secrets. The access key is a long-lived credential. If anyone exfiltrates it, your AWS account is compromised. Rotating it is annoying.

The new way: configure AWS to trust GitHub's OIDC provider. GitHub Actions presents a short-lived JWT to AWS that proves "this workflow ran on this branch in this repo." AWS exchanges it for a temporary credential. No long-lived keys exist anywhere.

To set this up:

In AWS IAM, create an Identity Provider pointing at `token.actions.githubusercontent.com`. Then create a role with a trust policy that allows that provider, scoped to your specific GitHub repo. Then put the role's ARN in your GitHub Variables.

The full step-by-step lives in `docs/09-aws-account-and-iam.md`.

## Required status checks

In GitHub Settings → Branches → Branch protection rules for `main`: enable "Require status checks to pass before merging" and select the CI job names from the dropdown. Once enabled, a PR cannot merge unless those checks pass.

Make sure to include all matrix jobs in the required list. Otherwise students will figure out that a failing test in one service still lets the PR merge.

## Failure scenarios to demonstrate

The pedagogical move in this lecture: deliberately break CI a few times and let students see what happens.

Push a syntax error in a route file. Watch the lint job fail. Show how to read the log to find the error.

Push a failing test. Watch the test matrix go red for that one service.

Push a Dockerfile that copies a file that doesn't exist. Watch the docker-build job fail with a specific error.

These exercises build the muscle of "read the failure, fix it, push again." Students who have only ever run code locally don't have this muscle yet.

## Speed optimizations worth doing

Cache `node_modules` — done via `setup-node`'s built-in cache.

Cache Docker layers — done via `cache-from`/`cache-to`.

Run matrix jobs in parallel — done.

Skip CI for docs-only changes: add `paths-ignore: ['docs/**', '*.md']` to the trigger. Saves money and time.

Use larger runners for slow jobs: GitHub offers larger-vCPU runners as a paid feature. Worth it for repos with heavy CI.

## Things to avoid

Don't run E2E tests on every PR. They're slow. Run them on push to main and before deploy.

Don't run the full security scan on every PR. Run it weekly and on dependency-change PRs.

Don't echo secrets to logs. GitHub masks known secrets, but if you do `echo "key is ${SECRET}"`, you might leak.

Don't commit a `.env` file with real secrets even by accident — `git filter-branch` is painful. Pre-commit hooks like `gitleaks` catch these.

## What students should produce

A repo where merging a PR with a failing test is impossible. A successful run of the CI workflow showing all jobs green. A deliberately-broken PR they can use to demonstrate "CI is doing its job."

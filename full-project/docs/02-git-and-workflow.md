# 02 — Git, GitHub, and the Team Workflow

If the students take one thing away from this lecture, it should be: **git is not a backup system, it is a collaboration protocol**. Treat every commit as a message to a future engineer (often yourself in six months) explaining why a change was made.

## Repository setup

Create a new GitHub repository named `ecommerce-microservices`. Make it public so the class can browse each other's work. Add a `.gitignore` that excludes `node_modules`, `dist`, `.env`, `coverage`, `.DS_Store`. Add a `README.md`. Commit and push. That is your first lecture-zero deliverable.

In the GitHub repo settings, turn on branch protection for `main`: require a pull request before merging, require at least one approving review, require status checks to pass before merging. This is what stops a tired engineer from pushing broken code directly to the deployable branch at 11pm on a Friday.

## The branching strategy

We use **trunk-based development**. The branch `main` is always deployable. Any work that takes more than a day gets a feature branch like `feat/checkout-flow` or `fix/jwt-expiry-bug`. Branches merge back to `main` via a pull request, and feature branches get deleted after merge. No long-lived `develop` branch, no release branches, no hotfix branches. Hotfixes are just commits to main that happen to be marked urgent.

This works because we deploy frequently. If you can deploy ten times a day, you don't need a special branch for hotfixes — they just go through the same pipeline. If you deploy once a quarter you need release branches; we don't, so we don't.

## Commit messages

Use the Conventional Commits format. The first line is `<type>(<scope>): <subject>`. Examples:

```
feat(auth): add password reset endpoint
fix(order): handle empty cart on checkout
chore(deps): bump axios from 1.6 to 1.7
docs(aws): clarify NAT vs IGW route table rules
```

Types are `feat`, `fix`, `refactor`, `chore`, `docs`, `test`, `perf`. The scope is which service or area. The subject is imperative, lowercase, no trailing period. If the change needs more explanation, leave a blank line and write a paragraph.

Why bother? Because in six months somebody is going to run `git log` to figure out why a thing changed, and they will thank you for the discipline.

## Pull request template

Save this as `.github/pull_request_template.md`:

```
## What does this change do?

## Why is it needed?

## How was it tested?

## Risks / rollback plan
```

Forcing every PR to answer these four questions catches more bugs than most static analysis tools. The "rollback plan" question is the one that surprises students — it changes how they design changes when they know they will be asked.

## Code review etiquette

Reviews are not about gatekeeping. They are about catching mistakes and spreading knowledge. The author has thought about this code for hours; the reviewer has not. So the reviewer's job is to ask "naive" questions — "why did you choose this approach?", "what happens if the database is down here?", "is the variable name clear?". The author's job is to make the change small enough that the reviewer can actually understand it in 15 minutes.

A good rule: a PR should change fewer than 400 lines. Big PRs hide bugs. Split them.

## The .gitignore

```
node_modules/
dist/
build/
.env
.env.local
.env.*.local
coverage/
.DS_Store
*.log
.vscode/
.idea/
```

The most important entry is `.env`. Never commit secrets. If you commit a secret by accident, rotate it immediately — git history does not forget.

## Tagging releases

Once we have CI/CD wired up, every push to `main` will produce a Docker image tagged with the git SHA. We also tag formal releases using semantic versioning: `v0.1.0`, `v0.2.0`, etc. The pattern is `git tag -a v0.2.0 -m "Add notification service" && git push origin v0.2.0`. CI/CD picks up tags and can do a separate "promote to prod" workflow on tagged releases.

## What students should produce

A repository with a clean `main` branch, branch protection enabled, the PR template installed, a working README, and at least one merged PR that follows all the conventions above. Make them go through the full motion at least once before moving to lecture 3 — the muscle memory matters.

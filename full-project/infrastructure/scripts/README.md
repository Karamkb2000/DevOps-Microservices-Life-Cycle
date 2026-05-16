# Infrastructure scripts

These bash scripts complement the AWS console walkthrough. The console walks you
through the **architecture** and **decisions**; these scripts automate the
repetitive parts (image building, deploys, migrations).

## Order of operations (first-time setup)

1. **`00-aws-prereqs.sh`** — verify your laptop has `aws`, `docker`, `jq` and
   that AWS credentials work.
2. **Build the AWS infrastructure manually** via the console, following
   `docs/10-aws-networking-vpc.md` onward. This creates:
   - VPC, subnets, route tables, IGW, NAT
   - Security groups, NACLs
   - RDS PostgreSQL
   - S3 buckets (`ecommerce-staging-config`, `ecommerce-staging-static`)
   - SQS queue + DLQ
   - IAM roles (instance role, deploy role)
   - ALB + target groups
   - Launch template referencing `03-user-data.sh`
   - Auto Scaling Group
   - CloudFront distribution
3. **`01-create-ecr-repos.sh`** — create the six ECR repos.
4. **`02-build-and-push.sh`** — build all images and push to ECR.
5. **`05-db-migrate.sh`** — run schema migrations against RDS.
6. **`04-deploy.sh`** — full pipeline: build → push → S3 → instance refresh.

## Order of operations (every subsequent deploy)

Once CI/CD is wired up, you just merge to `main` and GitHub Actions does steps
2 + 6 for you. The scripts here are the manual fallback (and what students
should run by hand during the lectures before we wire up Actions).

# 09 — AWS Account Setup and IAM

This is where students stop running on their laptops and start running in the cloud. Before any infrastructure goes up, the account itself needs to be set up correctly. Get this wrong and you spend the rest of the course fighting permission errors and security warnings.

## The root account

When you sign up for AWS, the email you registered with becomes the **root user**. The root user has unrestricted access to everything in the account — billing, deletion, account closure. You should never use it for day-to-day work.

The rules for the root account are non-negotiable:

Use a long, randomly generated password from a password manager.

Enable multi-factor authentication immediately. Hardware key if you have one, an authenticator app (Authy, 1Password, Google Authenticator) if not. SMS-based MFA is the weakest form — only use it if nothing else is available.

Lock the root credentials in a password manager. Do not write them on a sticky note. Do not save them in your browser.

The only things you should ever do as root: initial account setup, changing the root password, closing the account, recovering access. Everything else: use an IAM user or role.

## Set up billing alarms today

Before you create a single resource, go to **Billing → Budgets** and create a budget. Suggested values for a teaching project:

A monthly budget of \$50 with an alert at 80% of forecast. Email goes to the student's address.

A separate alert at \$100 hard ceiling. If you blow past this, something is wrong — go investigate.

The reason: a misconfigured NAT gateway or an unencrypted public S3 bucket can rack up serious charges before you notice. The alarm is your tripwire.

## Account aliases

In **IAM → Account settings**, set an account alias like `karam-devops-class-2026`. Once set, you can sign in at `https://<alias>.signin.aws.amazon.com/console` instead of using the 12-digit account number. Easier for students to remember.

## IAM Users vs IAM Roles vs IAM Groups

**IAM User**: a permanent identity with long-lived credentials (password for console, access keys for CLI). Use these sparingly — only for humans or for legacy integrations that can't use roles.

**IAM Group**: a collection of users that share permissions. The pattern is: create groups (`Admins`, `Developers`, `Auditors`), attach policies to groups, add users to groups. Never attach a policy directly to a user.

**IAM Role**: an identity that can be **assumed** by other identities (users, services, federated identities). Roles don't have long-lived credentials. When something assumes a role, it gets short-lived (15-minute to 12-hour) temporary credentials. Roles are how AWS prefers everything to authenticate.

For our project we have these roles:

`ecommerce-ec2-instance-role` — attached to the EC2 launch template. Lets instances pull from ECR, write to CloudWatch logs, send to SQS, send via SES, read from S3 config bucket. The EC2 instance assumes this role automatically.

`ecommerce-github-actions-deploy-role` — trusted by the GitHub OIDC provider. Lets the CI/CD workflow push to ECR, upload to S3, trigger ASG instance refresh.

`ecommerce-bastion-role` — for the bastion instance, lets you SSM into private instances.

## The principle of least privilege

Every role and every policy should grant **only** the permissions the workload actually needs. Not more.

The pattern: start with no permissions, run the workload, watch it fail, look at the failure, add the specific permission that was missing. Repeat. After a week you'll have a minimal policy.

The anti-pattern: attach `AdministratorAccess` "for now." It always lives forever. Every time you do this you create an attacker's dream foothold.

## Day-1 IAM setup steps

These are the steps every student does once, in order:

Step one. Sign in as root. Set a strong password. Enable MFA.

Step two. Set up billing alarms.

Step three. In IAM, create a group called `Admins` with the `AdministratorAccess` policy attached. We'll narrow this later but during the course Admins is fine.

Step four. Create your own IAM user (e.g., `karam-admin`). Generate a password, enable MFA for this user too. Add it to the `Admins` group. From now on, sign out of root and sign in as this user.

Step five. Generate an access key for your IAM user **only if you need CLI access**. We will need it to run scripts, so yes. Store the access key in `~/.aws/credentials` or use `aws configure`. Never commit access keys to git.

Step six. (Later, when we wire CI/CD): configure GitHub Actions OIDC, create the deploy role, lock the access key away.

## Configuring AWS CLI

```bash
aws configure
# AWS Access Key ID: AKIA...
# AWS Secret Access Key: ...
# Default region name: us-east-1
# Default output format: json
```

Verify with `aws sts get-caller-identity`. You should see your account number, user ID, and the ARN of your IAM user.

## GitHub Actions OIDC setup (the next-class preview)

Once we get to CI/CD, we'll set up OIDC. The high-level steps:

In IAM → Identity Providers, add a new provider. Type: OpenID Connect. URL: `https://token.actions.githubusercontent.com`. Audience: `sts.amazonaws.com`.

Create a role with the following trust policy:

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": { "Federated": "arn:aws:iam::<ACCOUNT_ID>:oidc-provider/token.actions.githubusercontent.com" },
    "Action": "sts:AssumeRoleWithWebIdentity",
    "Condition": {
      "StringEquals": { "token.actions.githubusercontent.com:aud": "sts.amazonaws.com" },
      "StringLike":   { "token.actions.githubusercontent.com:sub": "repo:<YOUR_ORG>/<YOUR_REPO>:*" }
    }
  }]
}
```

Attach a permissions policy that allows ECR push, S3 write to the config bucket, and `autoscaling:StartInstanceRefresh` on the ASG.

Put the role ARN in your GitHub repo as a variable `AWS_DEPLOY_ROLE_ARN`. The workflows already reference it.

## Common student traps

A student logs in with root and creates resources. Now those resources can only be deleted from root. Fix it by re-creating as an IAM user. Don't normalize root usage.

A student commits AWS access keys to a public repo. GitHub will detect this and email AWS within minutes, and AWS will quarantine the keys. Even so, rotate immediately. Use `git filter-branch` or `git filter-repo` to remove the secret from history.

A student creates resources in `us-west-2` while the rest of the class is in `us-east-1`. Now nothing matches. Set a default region in `~/.aws/config` and verify with `aws configure get region`.

A student deletes their IAM user by accident and locks themselves out. Recover from root.

## What students should leave with

A locked-down root account, an IAM user with admin permissions, MFA on both, a budget alarm, the AWS CLI working from their terminal, and the discipline to never use root again unless they're recovering or closing the account.

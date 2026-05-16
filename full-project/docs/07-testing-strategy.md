# 07 — Testing Strategy

Testing is the part of DevOps everyone agrees is important and then half of teams skip. We don't skip it because every untested change becomes an incident on someone's pager.

## The pyramid

The standard guidance is the test pyramid: many unit tests at the base, fewer integration tests in the middle, very few end-to-end tests at the top. The pyramid exists because of cost: unit tests are fast and cheap to write; E2E tests are slow and brittle. Spending all your testing budget at the top buys you confidence slowly and painfully.

Concrete numbers we aim for in this project:

Unit tests cover individual functions and route handlers with mocked dependencies. Target: every service has at least 60% line coverage. They run in milliseconds. Each PR runs them.

Integration tests cover a service against a real Postgres. They use a Postgres test container that spins up per test run. Target: one happy-path integration test per route. They run in seconds. Each PR runs them.

Contract tests cover one service calling another. We use a "consumer-driven contract" approach: the order-service ships a contract describing the requests it makes to product-service, and product-service's CI verifies it still matches. Target: one contract per inter-service call.

End-to-end tests exercise the full stack from the browser. We use Playwright. Target: three or four happy-path flows (register → browse → checkout → see email). They run on main and before deploy. They take minutes, not seconds.

## What to test, what not to test

Test behavior, not implementation. `it('rejects login with bad password')` is good. `it('calls bcrypt.compare with the hashed password')` is bad — it locks you into the implementation, so a refactor breaks the test even when behavior is correct.

Don't test third-party libraries. You don't write a test that "verifies Express returns a 404 for unmatched routes" — Express does that, it's their problem.

Don't test trivial getters. If a function just returns a field, it's not interesting. Test the interesting transformations.

Always test error paths. The common pattern is "tests cover the happy path, prod blows up on an edge case." Force yourself to write the edge-case tests.

## Mocking strategies

We mock the `pg` pool in unit tests using `jest.mock('../src/db/pool', ...)`. The pattern lets us assert on the SQL strings or just return canned rows.

We mock other services (axios calls to product-service) using `nock` or `axios-mock-adapter`. For the contract tests, we replace these with the actual contract.

We do **not** mock the request/response objects. `supertest` lets us hit the real Express app over a fake HTTP socket — the route runs through real middleware and we get real responses.

## Test files in the repo

Each service has a `tests/` directory with `.test.js` files. Jest picks them up automatically. Run with `npm test` in any service directory. CI runs all of them in a matrix.

The auth-service tests demonstrate the common patterns:

`tests/auth.test.js` shows mocking the pool, validating 400 responses for bad input, success path for register, 409 path for duplicate email.

## Coverage reports

`npm test -- --coverage` produces a `coverage/` directory. Jest's `--coverage` flag works out of the box and prints a summary. We could upload to a service like Codecov for dashboards. The number is less important than the **trend**: if coverage drops on a PR, something's off.

## Integration tests (the next step)

The way to add a real Postgres test, in pseudo-code:

```javascript
const { GenericContainer } = require('testcontainers');
let pg;
beforeAll(async () => {
  pg = await new GenericContainer('postgres:15-alpine')
    .withEnvironment({ POSTGRES_DB: 'test', POSTGRES_USER: 'test', POSTGRES_PASSWORD: 'test' })
    .withExposedPorts(5432)
    .start();
  process.env.DB_HOST = pg.getHost();
  process.env.DB_PORT = pg.getMappedPort(5432);
  await runMigrations();
});
afterAll(async () => { await pg.stop(); });
```

This gives you a real Postgres per test run. Slower than unit tests, faster than nothing.

## End-to-end with Playwright

We don't ship Playwright tests in this project (out of scope for the time budget) but the pattern is straightforward:

```javascript
test('user can complete checkout', async ({ page }) => {
  await page.goto('http://localhost:8080');
  await page.click('text=Sign up');
  await page.fill('[placeholder=Email]', `test+${Date.now()}@example.com`);
  ...
});
```

Run against the local docker-compose stack in CI. They are slow but they catch the integrations the lower-level tests miss.

## What students should produce

Each student should add one new test to one service before the next lecture. The test should hit a route they haven't covered yet and assert both the happy path and one error case. We will review them in PR.

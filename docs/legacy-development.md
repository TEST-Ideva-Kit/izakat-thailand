# Legacy web/backend development

`apps/frontend` and `apps/backend` are retained legacy prototypes. The supported product is the local Flutter application in `apps/mobile`; this Compose file starts only PostgreSQL and Redis for local legacy tests. It does not provision or migrate a legacy production schema.

Run `npm install --ignore-scripts`, then `npm test` for database-free security checks. Use `npm run test:integration` only with `TEST_DATABASE_URL` targeting an isolated database whose name ends in `_test`; that command deliberately fails if it is absent. Finish with `npm run lint`, `npm run typecheck`, `npm run build`, `bash scripts/test-task-setup.sh`, and `docker compose config --quiet`.

Run `docker compose up -d postgres redis` only when their loopback ports are free. It does not build or deploy an application service. Authentication endpoints return HTTP 410 pending a real credential design; financial routes require MFA. Production calculation is unavailable. Synthetic unapproved calculation is USD-only, cannot use liabilities, and never represents a certified obligation. No new identity, FX, or religious-policy provider is configured here.

Do not use the development database for integration tests.

`npm run test:compose` checks both data services in a disposable Compose project with random loopback ports and cleans only that project's containers and volumes. An unavailable Docker daemon is a failing check, not a passing skip.

Integration tests require an existing empty/test-only database. With the Compose credentials, use a database named `izakat_integration_test` and set `TEST_DATABASE_URL=postgresql://izakat:izakat_dev_password@127.0.0.1:5432/izakat_integration_test` for `npm run test:integration`. Each suite owns a random schema and removes it after testing. Never point tests at the development database.

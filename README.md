# demo-turborepo

A Turborepo monorepo on Pipemesh: five services, three shared libraries,
and a dispatch pipeline that sends each revision only to the services the
change can affect.

```
libs/money   ─┬─ orders    payments   catalog
libs/events  ─┼─ orders    inventory  notifications
libs/http    ─┴─ every service
```

- `pipemesh.yaml` — the dispatch pipeline: a `graph` build fingerprints
  every service, and one `job_type: pipeline` job per service hands the
  revision over when something that service's jobs read changed.
- `.pipemesh/service.yaml` — each service's own pipeline: a `job_type: build`
  that builds and tests with Turborepo (the service and the packages it
  depends on, from the whole workspace; `checkout_fingerprint:` takes the
  graph's word for whether any of it changed), then staging and production, two
  `job_type: deploy` jobs that ship only a bundle that is new to them, or a
  changed deploy script (`checkout: [deploy]`).
- `turbo/fingerprint@1` (a Pipemesh component) — one file per service from
  Turborepo's task hashes (`turbo run build test --dry=json`): it changes
  exactly when a change can change the service.
- `vercel/turborepo-token@1` + `turbo/remote-cache@1` — each service
  build reads and writes Vercel's Remote Cache with no stored key: the
  job's Pipemesh identity is exchanged for a short-lived Turborepo token,
  and turbo is pointed at the cache with it.
- **The pnpm store** is a Pipemesh `cache:` keyed on `pnpm-lock.yaml`, shared by
  every job that installs: the remote cache holds what Turborepo builds, this
  one what pnpm downloads.
- **Test reports** — every package's `test` script also writes its
  results as Markdown (`tools/markdown-reporter.mjs`, a `node:test`
  reporter; a cached test task restores it), and each service's build shows
  its own in the job panel's Reports tab (`reports:`), passing or failing.
- `.pipemesh/checks.yaml` — pull requests build and test every package
  (`turbo run build test`), without the remote cache: proposed code never
  gets a token that could write to it.

Try it: change `libs/money` and only orders, payments and catalog receive
the revision; change a README and nothing does; change only an orders test
and orders builds and tests, then skips both deploys (identical bundle).

Each service pipeline lives under the dispatch pipeline on Pipemesh:
`/github.com/pipemesh/demo-turborepo/-/pipeline/<service>`.

The same shape on Bazel: [pipemesh/demo-bazel](https://github.com/pipemesh/demo-bazel).

Measured on pipemesh.dev: see the numbers in the commit history of this repository.

# 0007. A regress suite run by `make test`, on Linux and OpenBSD

- **Status:** Proposed
- **Recorded:** 28 November 2026

## Decision

Every repository with code has a regress suite, run by `make test`. A
`regress` target that does the same is welcome where OpenBSD habit
expects one. The suite runs on Linux and on OpenBSD. Every behaviour
change gets tests, and every bug fix a test that fails without it.

## Reason

kotare asked for `make regress`; joksh and deadman use `make test`, and
the ports framework's test step expects `test`, so that is the one
target every repository has. Linux is where cloud agent sessions run,
so tests that run there get run on every change; OpenBSD is where
pledge and unveil are real, so the tests must pass there too before a
release. deadman's tests found real problems this way, and its fuzzer
found an overflow that the tests had not.

## Open

- Whether `regress` should be the primary name instead, with `test`
  as the alias.
- CI on GitHub Actions for Linux, and possibly an OpenBSD VM, for the
  repositories that have code.

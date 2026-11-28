# 0006. Optional features are off by default

- **Status:** Accepted, 28 November 2026
- **Recorded:** 28 November 2026

## Decision

A feature that is optional is off until it is turned on.

## Reason

A user who has not asked for something should not get it, nor its bugs.
It keeps the default behaviour small enough to reason about, and lets
the off path be shown to be unchanged, as joksh does for `set -o
multiline` by running its tests with the option on a dumb terminal.
OpenBSD has the same habit, unveil having landed disabled. Proposed in
kotare.

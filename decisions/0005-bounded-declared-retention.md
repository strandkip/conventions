# 0005. Data a tool keeps has bounded, declared retention

- **Status:** Accepted, 28 November 2026
- **Recorded:** 28 November 2026

## Decision

Any data a tool keeps, logs included, has a limit on how long or how
much it keeps, and the limit is written in its manual. Where the base
system can enforce it, it does: newsyslog(8) for logs, with the entry
shipped in the port.

## Reason

Data that is kept without a limit becomes a disk-full outage or a
privacy problem, usually long after anyone remembers it is there. A
declared limit is one a reader can check. newsyslog is already on every
OpenBSD system and already what administrators look at. Proposed in
kotare, and consistent with deadman, which removes ping and state files
for checks no longer configured.

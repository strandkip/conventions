# 0002. AI assistance is disclosed, and AI-written code stays out of OpenBSD base

- **Status:** Accepted, 28 November 2026
- **Recorded:** 28 November 2026

## Decision

AI assistance is disclosed plainly and in advance, everywhere the work
goes. Mostly AI-written code is offered to OpenBSD as a port, never for
base. Only the maintainer sends anything upstream, and only small fixes
he can explain line by line go to tech@. No pull requests against any
upstream project.

## Reason

OpenBSD's project leader has said the project cannot accept AI-generated
code, because its copyright status is unknown and the submitter cannot
grant the licence the project needs; there is no written policy. The
objection is about provenance, not quality, so tests and review do not
cure it. A port is a different matter: deadman went to ports@ on 16
November 2026 with the disclosure up front. Disclosing first protects
the maintainer's name for every later submission; being found out
afterwards does the opposite. joksh and deadman already work this way,
and the `openbsd-contribution` skill sets out the details.

# 0004. C to style(9) with base libraries; scripts in POSIX sh and awk

- **Status:** Accepted for scripts; proposed for C
- **Recorded:** 28 November 2026

## Decision

C follows style(9) and uses only the libraries in OpenBSD's base
system. Scripts are POSIX sh and POSIX awk, everywhere, including
helpers that only ever run on OpenBSD. No ksh-isms, never perl, never
gawk extensions, no GNU-only options.

## Reason

The point of most Strandkip tools is to feel like part of OpenBSD:
small, readable, built from the base system, and acceptable as ports.
Base libraries mean no dependencies for a port to carry.

For scripts, kotare first proposed ksh, and joksh and deadman already
required POSIX sh, because their tests run on Linux under dash and
`bash --posix` as well as on OpenBSD. The maintainer settled it on 28
November 2026 in favour of POSIX sh at all times: a published standard
is a sturdier foundation than any one shell's behaviour, OpenBSD's ksh
included, which can change at the whim of people outside the project.
It also means one rule to check rather than two, and every script runs
wherever the tests do. Perl is in OpenBSD base, but it is a dependency
everywhere else and a second language to review.

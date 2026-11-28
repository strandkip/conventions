# 0009. No GNU extensions

- **Status:** Accepted, 28 November 2026
- **Recorded:** 28 November 2026

## Decision

Nothing depends on GNU extensions. awk means POSIX awk; sed, grep,
find, date, stat, xargs, tar and the other utilities are used only with
the options POSIX gives them. Makefiles are BSD make, with `bsd.*.mk`
where the program is OpenBSD's, or plain POSIX make, and never use GNU
make features. C uses no GNU language extensions beyond what style(9)
code in OpenBSD base already relies on.

## Reason

The maintainer's rule, stated on 28 November 2026: he is not in favour
of GNU extensions to things. It also follows from the rest of these
conventions. The tools are meant for OpenBSD, which does not ship GNU
userland, and the tests run on Linux too, so anything that only works
with GNU options passes in one place and fails in the other, usually
the one nobody looked at. deadman already learnt this: `stat -c` and
`touch -d @SECONDS` are GNU-only, so its tests carry a small C helper
instead. The same reasoning as for POSIX sh in
[0004](0004-languages-and-libraries.md) applies: a published standard
is a firmer foundation than any one implementation's additions.

## How to check

Run scripts and tests under dash and `bash --posix` as well as OpenBSD's
sh, and on OpenBSD itself before a release. On Linux, busybox's awk,
sed and grep are a cheap stand-in for a non-GNU userland.

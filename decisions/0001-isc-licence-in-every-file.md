# 0001. ISC licence, with a header in every source file

- **Status:** Accepted, 28 November 2026
- **Recorded:** 28 November 2026

## Decision

Strandkip's own code is under the ISC licence, in the wording OpenBSD
uses (`/usr/share/misc/license.template`), with the copyright line
`Copyright (c) YEAR Joe Abley`. Every repository has a `LICENSE` file,
and every source file it owns carries the header. A script checks both.
Code from elsewhere keeps its own licence and headers.

## Reason

deadman, openbsd-smarthost and ruru had already chosen ISC
independently, and kotare asked for it: it is OpenBSD's preferred
licence, which matters for code that is meant to become ports. The
copyright line varied ("Joe Abley", "Joe Abley" with an address,
"Joseph Abley"), and ruru used the newer "and/or" wording; one form ends
that. A header in every file keeps the terms with the code when files
are copied out of the repository, and a script is the only way that
stays true.

Existing repositories adopt this in their next ordinary change, not in
a sweep of their own.

The copyright line has no contact address: the maintainer knows of no
reason it would need one, and the repository says where to reach him.

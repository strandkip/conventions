# Strandkip conventions

How work is done in every repository under github.com/strandkip, by
people and by coding agents alike. Each repository's `AGENTS.md` covers
what is specific to it, and wins where it says so explicitly; this file
covers the rest. The reasons are in [decisions/](decisions/README.md).

Everything here is public. So is everything in every repository unless
it says otherwise; private material lives in strandkip/private.

## Who decides

- One maintainer, Joe Abley (`ableyjoe`), owns every repository. Only he
  merges, tags, releases and signs. Agent sessions cannot push tags
  anyway, so do not try.
- Work arrives as pull requests, one logical change each.
- Agents assign each pull request they open to the maintainer. GitHub
  will not request a review from the account that opened it, which is
  the maintainer's own, so the assignment is the request. Do not mention
  the refusal: it is expected.
- Propose design changes, and agree them, before building them. Record
  the outcome as a decision record, in the repository it affects or here
  if it affects more than one.
- Anything to be run on the maintainer's own machines is given as
  commands to type, one step at a time, with a request for their output.
  He uses ksh and doas.

## Licence

- Strandkip's own code is under the ISC licence, in OpenBSD's wording,
  with the copyright line `Copyright (c) YEAR Joe Abley`
  ([0001](decisions/0001-isc-licence-in-every-file.md)).
- Every repository has a `LICENCE` file, spelt the British way, and
  every source file it owns carries the licence header.
  `tools/check-licence` in this repository checks both.
- Code taken from elsewhere keeps its own licence and headers, untouched.
  A fork changes upstream's files as little as it can.
- Every `LICENCE`, and every licence header, ends with the paragraph in
  [0010](decisions/0010-no-claim-where-no-copyright.md): where any part
  is not protected by copyright, the author claims no rights in it.
- Each README's licence section says that the code was written mostly
  with an AI model, and that it is not settled whether copyright applies
  to such code; where it does, these are the terms, and where it does
  not, nothing restricts its use.

## AI assistance

([0002](decisions/0002-ai-assistance-is-disclosed-and-stays-out-of-base.md))

- Disclose it, plainly and before anyone asks: in READMEs, in mail to
  upstream projects, in port submissions. Never reword generated code to
  hide where it came from.
- Mostly AI-written code is offered to OpenBSD as a port, with the
  disclosure, and never proposed for base. Small fixes that the
  maintainer can explain line by line may go to tech@, by him alone.
- Never open a pull request against openbsd/src or any other upstream.
  For anything meant for OpenBSD, load the `openbsd-contribution` skill
  first and follow it.
- Commits made by an agent session are authored by the agent, with the
  trailers the session supplies; commits the maintainer makes himself
  are his ([0003](decisions/0003-commit-authorship.md)). Existing
  history is not rewritten to match.

## Code

([0004](decisions/0004-languages-and-libraries.md))

- C to style(9), using base libraries only. pledge(2) and unveil(2)
  throughout on OpenBSD, no-ops elsewhere. Builds with `bsd.prog.mk`
  where the program is OpenBSD's.
- Manual pages in mdoc, clean under `mandoc -T lint`. Keep the README and
  manual in step with the code, in the same commit.
- Scripts are POSIX sh and POSIX awk, always, including helpers that
  only ever run on OpenBSD. No ksh-isms, never perl.
- No GNU extensions, anywhere: when we say awk we mean awk, not gawk,
  and the same goes for sed, grep, find, date, stat, xargs, tar and the
  rest. Use only the options POSIX gives them, and check the OpenBSD
  manual page when unsure. Makefiles are BSD make, using `bsd.*.mk`
  where the program is OpenBSD's, or plain POSIX make; never GNU make
  features ([0009](decisions/0009-no-gnu-extensions.md)).
- Optional features are off by default
  ([0006](decisions/0006-optional-features-off-by-default.md)).
- Any data a tool keeps has a bounded retention that is written down,
  and enforced where possible by newsyslog(8)
  ([0005](decisions/0005-bounded-declared-retention.md)).
- Secrets, tokens, real hostnames of the maintainer's machines and
  security problems not yet fixed never go into a repository.

## Tests

([0007](decisions/0007-tests.md))

- Every repository has a regress suite, run by `make test`. A `regress`
  target that does the same is welcome where OpenBSD habit expects one.
- The tests run on Linux and on OpenBSD, with pledge and unveil in force
  on OpenBSD.
- Every behaviour change gets tests; every bug fix gets a test that fails
  without the fix. Break the code on purpose to check that the tests
  notice.
- Where the code parses input from outside, fuzz it under ASan and
  UBSan. Compiler and analyser warnings are compared with the baseline,
  and only new ones reported.
- Each commit in a series builds and passes on its own.

## Review

([0011](decisions/0011-review-by-a-second-model.md))

- Every repository with code calls the review workflow in
  [review/](review/README.md), so that each pull request gets a review
  from a second model, Lumo, against these conventions and its
  `AGENTS.md`.
- The review is advice. Whoever drives the pull request checks every
  finding against the code before acting on it, and answers each by
  number: confirmed and fixed, with a test; wrong, and why; or left for
  an issue.
- To ask for another review after changes, add the label `review`.
- ([0012](decisions/0012-a-second-look-at-the-answers.md)) Once every
  finding is answered, add the label `answered`: the reviewer checks
  the answers against the code, once, and the pull request is labelled
  `consensus` or `no-consensus`. Where there is no consensus, the
  maintainer reads the rows still disputed before merging.

## Writing

- Plain British English. One space after a full stop. English plurals,
  not Latin ones.
- Commit messages: a short imperative subject, then why. Plain ASCII,
  wrapped at 72 columns. OpenBSD-style prefixes (`ksh:`) where the
  repository uses them.

## Context for agents

([0008](decisions/0008-agent-context-files.md))

- `AGENTS.md` holds a repository's context: what it is for, why it is
  the way it is, what was learnt the hard way, how to build and test it.
  It opens by pointing here.
- `CLAUDE.md` contains one line, `@AGENTS.md`, so that Claude Code loads
  it.
- Where sessions span days, leave a short curated note in
  `docs/context/` for the next one: what changed, what is undecided, what
  to do next. Never a transcript, and fit to publish.
- `.github/about` says what the repository is and what state it is in
  ([0013](decisions/0013-each-repository-describes-itself.md)). Change
  it in the same pull request as work that makes it untrue; a nightly
  job copies it to GitHub and to the organisation's profile page.
- Facts about the maintainer and his machines that are not fit for a
  public repository belong in the Claude project's memory, not here.

# Decision records

Decisions that affect more than one Strandkip repository, one record
each. A decision that affects only one repository is recorded there.

New records take the next free number. Numbers are never reused or
renumbered: a reversed decision keeps its record, with its status
changed to Superseded and a link to the record that replaces it.

A record has a status (Proposed, Accepted or Superseded), the date it
was recorded, the decision, and the reason.

| Record | Decision | Status |
| --- | --- | --- |
| [0001](0001-isc-licence-in-every-file.md) | ISC licence, with a header in every source file, checked by a script | Accepted |
| [0002](0002-ai-assistance-is-disclosed-and-stays-out-of-base.md) | AI assistance is disclosed, and AI-written code stays out of OpenBSD base | Accepted |
| [0003](0003-commit-authorship.md) | Agent sessions author their own commits | Accepted |
| [0004](0004-languages-and-libraries.md) | C to style(9) with base libraries; scripts in POSIX sh and awk | Accepted |
| [0005](0005-bounded-declared-retention.md) | Data a tool keeps has bounded, declared retention | Accepted |
| [0006](0006-optional-features-off-by-default.md) | Optional features are off by default | Accepted |
| [0007](0007-tests.md) | A regress suite run by `make test`, on Linux and OpenBSD | Accepted |
| [0008](0008-agent-context-files.md) | `AGENTS.md` holds the context, `CLAUDE.md` points at it | Accepted |
| [0009](0009-no-gnu-extensions.md) | No GNU extensions, in utilities, make or awk | Accepted |
| [0010](0010-no-claim-where-no-copyright.md) | Every `LICENCE` disclaims any claim where no copyright subsists | Proposed |
| [0011](0011-review-by-a-second-model.md) | Every pull request is reviewed by a second model, and its findings checked | Proposed |
| [0012](0012-a-second-look-at-the-answers.md) | The reviewer checks the answers to its review, once, for consensus | Proposed |
| [0013](0013-each-repository-describes-itself.md) | Each repository describes itself in `.github/about`, and a nightly job copies it out | Proposed |

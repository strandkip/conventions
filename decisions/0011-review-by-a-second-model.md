# 0011. Every pull request is reviewed by a second model

- **Status:** Proposed
- **Recorded:** 12 December 2026

## Decision

Every pull request in a repository with code gets an automated review
from a language model other than the one that wrote it, against these
conventions and the repository's `AGENTS.md`. The model is Lumo Max,
through Proton's Lumo API; the brief, the script and the reusable
workflow are in [review/](../review/README.md), and each repository
turns it on with one small workflow file.

The review is advice. It never approves and never blocks a merge.
Nothing is changed on its word alone: whoever is driving the pull
request, usually the agent session that opened it, checks each finding
against the code and answers it by number, as confirmed and fixed (with
a test, as [0007](0007-tests.md) asks), wrong and why, or left for an
issue. The maintainer reads the answers, not the raw review.

A pull request is reviewed once, when it is opened or marked ready;
adding the label `review` asks again. Drafts and pull requests from
forks are not reviewed. The job that holds the API key can read the
repository and write nothing; the job that posts the review never sees
the key.

## Reason

Most of the code here is written by Claude, and a model reviewing its
own work shares its blind spots. On 11 December 2026 the maintainer had
Lumo review strandkip/tui by hand: it found one real bug and made two
claims that were wrong, and checking each claim against the code is
what told them apart. This makes that routine, and keeps the checking,
since a reviewer that is right two times in three still needs it.

Lumo was chosen after looking at what was on offer in December 2026.
Gemini's free GitHub reviewer had been shut down in July, and GitHub
Models with it. Copilot's review and OpenAI's need paid plans with
those vendors. Cloudflare's Workers AI is free in small amounts, but
its free models are weaker, and the account has a budget alert rather
than a cap. Lumo keeps no logs, does not train on what it is sent, runs
in Switzerland and the EU, and is paid for by prepaid credit that comes
with the maintainer's Proton plan, so the credit is a hard monthly
limit. Its API is OpenAI-compatible, so changing reviewer later means
changing a URL, a model name and a key.

Repositories call the workflow at `@main`, not at a tag or commit.
Every change to it comes through a reviewed pull request here, merged
by the maintainer, and pinning would mean a pull request in every
repository for each change. Reopening a pull request does not ask
again; the label does.

A review on every push would multiply the cost by the number of fix-ups,
and a comment command would let anyone who can comment on a public
repository spend the credit; a label needs triage access.

## Still open

- Lumo Code, Proton's coding agent, can read a whole repository rather
  than a diff and the changed files. Its source was published on 10
  December 2026 but could not yet be built from it; try it once it can.
- Whether the reviews are worth their cost and the time spent checking
  them. Look again after a month of use.

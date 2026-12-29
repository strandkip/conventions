# conventions: context for agents

[CONVENTIONS.md](CONVENTIONS.md) is the rules for every Strandkip
repository, this one included, and [decisions/](decisions/README.md) the
reasons. This file covers what is specific to working on this
repository.

## What it is for

The conventions themselves, and the tools that every repository shares:
`tools/check-licence`, copied into each repository that runs it;
`tools/profile`, which strandkip/.github runs each night to copy each
repository's `.github/about` out (decision 0013); `tools/deploy-token`,
which the maintainer runs to give a Worker's repository its Cloudflare
token (its header says how it works); and the review by a
second model (decision 0011): `tools/review`, its three
briefs in `review/`, the reusable workflow `.github/workflows/review.yml`
that each repository calls, and `.github/workflows/full-review.yml`,
the review of a whole repository, started by hand.

## Things to know

- A change to `review.yml`, `tools/review` or a brief reaches every
  repository's next pull request at once, since callers use `@main`
  (decision 0011 says why). Test it here first: `review-pr.yml` reviews
  this repository's own pull requests with the copy on `main`, and
  `full-review.yml` can be run from a branch (Run workflow, choosing
  the branch), which uses that branch's `tools/review`.
- The API key reaches only the step that runs `tools/review`. Jobs that
  post have write permission and never see it. GitHub masks the secret
  in logs; `full-review.yml` also takes it out of any error text it
  posts, since that is not a log.
- Lumo streams its reasoning before the review, and the reasoning
  counts towards `max_tokens`: a whole-repository review of 200 KB or
  more can want 32,000.
- Agents in cloud sessions cannot download Actions artifacts or logs,
  which come from a storage host their network refuses. That is why
  `full-review.yml` posts to an issue.
- A new rule or a change to one is a decision record first, with the
  next free number, agreed with the maintainer before it is written
  into CONVENTIONS.md.

## Building and testing

    make test    # tests/review.sh, profile.sh and deploy-token.sh, under SH
                 # (sh by default), and check-licence

Run it under dash, bash --posix and an OpenBSD sh (oksh, or joksh from
strandkip/joksh) too. shellcheck and actionlint should be clean.

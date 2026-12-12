# Review by a second model

Every pull request gets a review from a language model that did not
write it, against [CONVENTIONS.md](../CONVENTIONS.md) and the
repository's `AGENTS.md`
([0011](../decisions/0011-review-by-a-second-model.md)). The model is
Lumo Max, through Proton's Lumo API, unless a repository asks for
another.

- [brief.md](brief.md): the reviewer's instructions.
- [../tools/review](../tools/review): builds the request, asks the
  model, and writes the review as Markdown. It runs anywhere with git,
  jq and curl.
- [../.github/workflows/review.yml](../.github/workflows/review.yml):
  the reusable workflow that runs it and posts the review.

## Turning it on in a repository

Add `.github/workflows/review.yml`, with the licence header:

```yaml
name: review

on:
  pull_request:
    types: [opened, reopened, ready_for_review, labeled]

jobs:
  review:
    if: github.event.action != 'labeled' || github.event.label.name == 'review'
    uses: strandkip/conventions/.github/workflows/review.yml@main
    permissions:
      contents: read
      pull-requests: write
    secrets:
      REVIEW_API_KEY: ${{ secrets.LUMO_API_KEY }}
```

A pull request is reviewed once, when it is opened or marked ready.
Pushes do not ask again, so that a long series of fixes costs one
review. To ask again, add the label `review`; the workflow takes it off
once it has posted, ready for next time.

Drafts and pull requests from forks are not reviewed.

## The key

The key is a Lumo API key, made in Lumo under API, Manage keys, and
stored as the secret `LUMO_API_KEY`:

- in the organisation's settings (Secrets and variables, Actions), for
  the public repositories; on GitHub's free plan, organisation secrets
  do not reach private ones;
- in each private repository's own settings, for those.

The credit is prepaid, so it is the monthly limit: when it runs out,
reviews fail and nothing else does.

## What one review costs

`tools/review` sends at most 200,000 bytes, about 50,000 tokens, and
lets the model write at most 8,000 tokens. At Lumo Max's prices in
December 2026 ($1.50 a million tokens in, $5 out), that is at most
about 12 cents, and a small change costs a few cents.

## Trying it by hand

At the top of the repository under review:

    REVIEW_API_KEY=... sh ../conventions/tools/review -b origin/main

Any OpenAI-compatible API will do: `-u` gives its base URL and `-m`
the model.

# Review by a second model

Every pull request gets a review from a language model that did not
write it, against [CONVENTIONS.md](../CONVENTIONS.md) and the
repository's `AGENTS.md`
([0011](../decisions/0011-review-by-a-second-model.md)). The model is
Lumo Max, through Proton's Lumo API, unless a repository asks for
another. The model can fetch nothing itself: it sees only what
`tools/review` sends, which is the diff, the changed files, and any
workflow that a changed workflow calls, in the repository itself or in
strandkip/conventions.

- [brief.md](brief.md): the reviewer's instructions.
- [brief-tree.md](brief-tree.md): the instructions for a review of a
  whole repository.
- [brief-check.md](brief-check.md): the instructions for checking the
  answers to a review ([0012](../decisions/0012-a-second-look-at-the-answers.md)).
- [../tools/review](../tools/review): builds the request, asks the
  model, and writes the review as Markdown. It runs anywhere with git,
  jq and curl.
- [../.github/workflows/review.yml](../.github/workflows/review.yml):
  the reusable workflow that runs it and posts the review.
- [../.github/workflows/full-review.yml](../.github/workflows/full-review.yml):
  a review of a whole repository, started by hand.

## Turning it on in a repository

Add `.github/workflows/review.yml`, with the licence header:

```yaml
name: review

on:
  pull_request:
    types: [opened, ready_for_review, labeled]

jobs:
  review:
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
once it has posted, ready for next time. The workflow decides which
labels it acts on, so the caller passes them all on.

Repositories that called it before 15 December 2026 have an `if:` line
under `review:` that passes on only `review`. It still works, but
leaves out `answered`; take the line out.

## Checking the answers

Once every finding has been answered by number, in comments on the
pull request, add the label `answered`
([0012](../decisions/0012-a-second-look-at-the-answers.md)). The model
is sent its review, the answers, what changed since the review, and
the pull request as it now stands (with any workflow it calls, as in a
review), and asked to check each answer
against the code: **agreed**, **not fixed** or **disputed**, with a
grade (concern, risk or unsafe) for any that is not agreed, and any
new problem a fix brought. It posts a "Second look" with a table, and
labels the pull request `consensus` or `no-consensus`.

The answers are the comments after the workflow's last review by
people with write access to the repository; anyone else's are left
out. There is one round: the author does not answer the second look.
Where there is no consensus, the disputed rows are what the maintainer
reads. Consensus means that neither model found anything still
standing among the review's findings; it is not proof that the change
is right.

Adding `answered` again, after more fixes, asks again. The label comes
off once the check has posted, and the earlier verdict with it. While
a new review asked for with `review` has not yet been posted,
`answered` is turned away with a note: answer the new review first.
A pull request with more than 2,000 comments is not checked.

[comments.sh](comments.sh) fetches the pull request's comments, and
[review.jq](review.jq) and [answers.jq](answers.jq) pick the review
and its answers out of them; `tests/review.sh` tests all three.

Drafts and pull requests from forks are not reviewed.

Models think aloud, and asking one not to was not enough. So the briefs
ask for a line, `=== FINDINGS ===`, between the working and the findings,
and `tools/review` posts only what follows it. If the line is missing,
everything is posted, folded up, with a note that says so.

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
lets the model write at most 16,000 tokens. At Lumo Max's prices in
December 2026 ($1.50 a million tokens in, $5 out), that is at most
about 16 cents, and a small change costs a few cents. A check of the
answers is bounded the same way, and costs about as much as the review
it checks.

## When the API fails

The answer is streamed, since Lumo's gateway gives up on a connection
that has been silent for three minutes, and a long review takes longer
than that to write. A failure that may pass (no connection, 408, 429,
any 5xx, or a stream that breaks off or stops with no end) is tried
twice more, after a minute and then three; `-w` changes the first
wait. If all three fail, the review is not written, and the error
names the model and URL. To ask again for a pull request, add the
label `review`.

## Trying it by hand

At the top of the repository under review:

    REVIEW_API_KEY=... sh ../conventions/tools/review -b origin/main

Any OpenAI-compatible API will do: `-u` gives its base URL and `-m`
the model.

## Reviewing a whole repository

`tools/review -a` reviews the repository as it stands at `-h` (HEAD by
default) rather than a change: every text file under the paths given,
or all of them, in path order, less any whose path matches a shell
pattern given with `-x`, as far as `-s` allows. Files that do not fit
are named at the end of the review, for a review of their own.

    REVIEW_API_KEY=... sh ../conventions/tools/review -a -s 300000 \
        -x package-lock.json -x 'regress/cases/*' src docs

The workflow `full-review` does the same in Actions, started from the
Actions tab (Run workflow) with the repository, paths and patterns, and
an issue in this repository to post the review on, or to say why there
is none. A review of a whole repository wants checking before anything
is done about it: what survives goes into an issue in the repository
reviewed. At 300,000 bytes, about
75,000 tokens, and 12,000 tokens out, one part costs at most about 17
cents.

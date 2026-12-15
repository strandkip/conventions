# 0013. Each repository describes itself, and a robot copies it out

- **Status:** Proposed
- **Recorded:** 15 December 2026

## Decision

Every public repository has a file `.github/about`: its one-line
description, its state (`planning`, `new`, `testing`, `working` or
`live`), and optionally a note on the state, a homepage, a longer
description for agents, and where it goes in the lists. The format is
at the top of [tools/profile](../tools/profile).

Whoever changes what a repository does, or what state it is in,
changes `.github/about` in the same pull request. The review
([0011](0011-review-by-a-second-model.md)) treats a stale one like a
README left out of step.

Each night a workflow in strandkip/.github runs `tools/profile` from
this repository's `main`. It copies each file into the repository's
GitHub description, homepage and `state-` topic, rebuilds the lists of
repositories in the organisation's profile page and its guide for
agents, adding each repository's latest release, and opens an issue on
any public repository that has no `.github/about`. Private
repositories are never listed.

## Reason

The profile page and the repositories' descriptions were written by
hand when each repository was made, and fell behind as soon as the
work grew or changed state. The maintainer cannot be relied on to
remember them, and should not have to.

A repository's description and topics are settings, not files: no
pull request carries them, nobody reviews them, and changing them
needs administrative rights that a workflow's own token does not have
and agent sessions should not hold. A file can be changed by the same
pull request that makes it true, and reviewed with it. One token,
held by one workflow in strandkip/.github, then does the copying.

The tool lives here rather than in strandkip/.github because agent
sessions cannot reach repositories whose names begin with a full stop,
and the code should be where agents can maintain and test it.

## Still open

- The workflow needs a fine-grained token, `PROFILE_TOKEN`, owned by
  strandkip, with Administration and Issues read and write and
  Contents read on all repositories. Without it, the lists are still
  rebuilt, but descriptions and topics are not set and no issues are
  opened.

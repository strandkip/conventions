# 0003. Agent sessions author their own commits

- **Status:** Accepted, 28 November 2026
- **Recorded:** 28 November 2026

## Decision

A commit made by an agent session is authored by the agent, with the
trailers the session supplies. A commit the maintainer makes himself is
his. Existing history is not rewritten to match.

## Reason

The repositories disagreed: joksh, openbsd-smarthost and ruru have
Claude as the author, and deadman has the maintainer as the author with
a `Co-Authored-By` trailer. Making the agent the author is the plainer
form of the disclosure in [0002](0002-ai-assistance-is-disclosed-and-stays-out-of-base.md):
`git log` and `git blame` say who wrote what without anyone reading
trailers. It is also what cloud sessions do by default. Rewriting
deadman's history would break its tags and its submitted port for no
gain.

## Alternative considered

- The alternative was the maintainer as author everywhere, with trailers.
  It reads as stronger ownership, at the cost of hiding authorship one
  level down.

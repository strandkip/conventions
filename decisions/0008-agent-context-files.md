# 0008. `AGENTS.md` holds the context, `CLAUDE.md` points at it

- **Status:** Accepted, 28 November 2026
- **Recorded:** 28 November 2026

## Decision

Each repository keeps its context for agents, and for people, in
`AGENTS.md`, which opens by pointing at these conventions. `CLAUDE.md`
contains only `@AGENTS.md`. Cross-repository decisions live here; a
repository's own decisions live in that repository.

## Reason

`AGENTS.md` is read by agents other than Claude, and by people, so it
should hold the substance. Claude Code loads `CLAUDE.md`, so without the
one-line pointer it may never see `AGENTS.md`; joksh had exactly that
gap. Keeping decisions in git, rather than in chat history or in a
skill, means they outlive any one conversation, can be reviewed in a
pull request, and are not copied into places where they drift apart.

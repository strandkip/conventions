# strandkip/conventions

How work is done in the Strandkip repositories, and why.

- [CONVENTIONS.md](CONVENTIONS.md): the rules, for people and for coding
  agents alike.
- [decisions/](decisions/README.md): the reasons, one record each.
- [review/](review/README.md): the review of every pull request by a
  second model, and how a repository turns it on.
- [tools/profile](tools/profile): copies each repository's
  `.github/about` into its GitHub description and topics, and into the
  organisation's profile page; strandkip/.github runs it each night.
- [tools/deploy-token](tools/deploy-token): gives a repository's deploy
  job a new Cloudflare token that only its main branch can use, and
  replaces it when run again.
- [tools/check-licence](tools/check-licence): checks that a repository
  has an ISC `LICENCE`, ending with the paragraph for parts without
  copyright, and a licence header in every source file it owns.

This repository's own context for agents is in [AGENTS.md](AGENTS.md).
Each repository's `AGENTS.md` points here and covers what is specific to
it. The organisation's GitHub profile page and default `SECURITY.md` are
in strandkip/.github, which coding agents in cloud sessions cannot
reach, so the living rules are kept here instead.

## Licence

ISC; see [LICENCE](LICENCE). Written mostly with an AI model; it is not
settled whether copyright applies to such work. Where it does, these are
the terms, and where it does not, nothing restricts its use.

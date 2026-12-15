# 0012. The reviewer checks the answers to its review, once

- **Status:** Proposed
- **Recorded:** 15 December 2026

## Decision

Once the author of a pull request has answered every finding of the
review by number ([0011](0011-review-by-a-second-model.md)), it adds
the label `answered`. The review workflow then sends the reviewing
model its own review, the answers, what changed since the review, and
the pull request as it now stands, under
[review/brief-check.md](../review/brief-check.md), and asks it to judge
each answer from the code: **agreed**, **not fixed** or **disputed**.
Any row not agreed carries a grade, **concern**, **risk** or
**unsafe**, and a problem that a fix brought in is reported as **new**.

The workflow posts the result as a "Second look" and labels the pull
request `consensus` if every row is agreed, and `no-consensus`
otherwise, or if the answer cannot be read. There is one round: the
author does not answer the second look, and the model does not see the
answers again unless the label is added again after further changes.
Where there is no consensus, the rows still disputed go to the
maintainer, who decides.

The answers are the comments made after the workflow's last review by
people with write access to the repository. Nobody else's comments are
sent, since anyone may comment on a public repository.

## Reason

Under 0011 the reviewer raises findings, the author answers them, and
the author has the last word. The maintainer then merges, usually on
the strength of the answers alone. An answer that wrongly calls a
finding mistaken, or a fix that does not fix, goes unchallenged: the
one party placed to notice never sees the answer.

The model is the same one as in multi-crew flying. The pilot
monitoring checks the pilot flying, and the training for it, multi-crew
cooperation and crew resource management, came out of accidents in
which a first officer saw the problem and did not press it, or was not
heard. The parts that carry over are written into the brief: the
monitor's job is to find mistakes, not to agree; the author's
confidence and seniority count for nothing against the code; a
call-out that goes unanswered is not settled; concerns are graded, so
that the strength of the words matches the stakes; and a concern
raised twice without a satisfying answer goes to the captain, here the
maintainer. The second challenge is the check, so one round is enough,
and it stops two models arguing in circles at the maintainer's
expense.

Agreement between two models is not proof. They may share a blind
spot, and the check covers only what the first review raised. So
`consensus` says that nothing raised is still standing, and the second
look says as much. A model may also simply agree with a confident
answer; the brief requires a reason from the code for **agreed** as
much as for a dispute, and the tests hold the workflow to treating any
disputed, not fixed or new row as no consensus, whatever the model's
last line says.

The trigger is a label rather than a comment because agent sessions
post as the maintainer's account, so the author of a comment says
nothing about whether it is an answer, and because adding a label
needs triage access, as with `review`.

## Still open

- Whether consensus turns out to be a useful signal: after a month,
  compare pull requests merged with and without it against what went
  wrong later.
- Callers written before this decision pass on only the label
  `review`; each needs its `if:` line removed for `answered` to reach
  the workflow.

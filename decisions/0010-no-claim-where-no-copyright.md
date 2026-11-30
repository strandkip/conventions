# 0010. No claim where no copyright subsists

- **Status:** Proposed
- **Recorded:** 30 November 2026

## Decision

Every `LICENCE` ends with a paragraph saying that where any part of the
software is not protected by copyright, the author claims no rights in
it and anyone may use it without restriction:

    Where any part of this software is not protected by copyright, the
    author claims no rights in it, and anyone may use, copy, modify and
    distribute it for any purpose without restriction. The disclaimer
    above applies to it too.

The ISC text above it stays exactly as OpenBSD has it. Each README's
licence section says the same in a sentence, next to the AI disclosure
that [0002](0002-ai-assistance-is-disclosed-and-stays-out-of-base.md)
requires. Every source file's licence header ends with the same
paragraph, after the disclaimer. `tools/check-licence` checks both.

## Reason

On ports@, deadman's disclosure drew the objection that AI-written code
may have no copyright, so the ISC grant would be void and
`PERMIT_PACKAGE` could not be Yes. The conclusion does not follow: a
part with no copyright has no owner to restrict it, and the parts a
person did author are under ISC, so either way redistribution is
allowed. Saying so in the `LICENCE` means nobody has to argue it, and
whichever way the law settles, the terms come out the same.

The paragraph claims nothing, rather than dedicating anything to the
public domain, because nobody can dedicate what they do not own. It
keeps the warranty disclaimer, so that the public parts are not offered
with more promises than the rest.

The headers carry it too. Legally that adds nothing, since a part with
no copyright is free whatever its header says, but a reviewer reading
one file should not find terms that look different from `LICENCE`.
This was settled on 30 November 2026, after the first version of this
record left the headers alone, and before deadman 1.2 was tagged.

This does not answer the other risk raised on the list: that a model
reproduces someone else's copyrighted code. That one is met by writing
from manual pages, RFCs and papers, never from code under another
licence, and by saying so when asked.

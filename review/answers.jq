#
# Copyright (c) 2026 Joe Abley
#
# Permission to use, copy, modify, and distribute this software for any
# purpose with or without fee is hereby granted, provided that the above
# copyright notice and this permission notice appear in all copies.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
# WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
# MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR
# ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
# WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN
# ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF
# OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.
#
# Where any part of this software is not protected by copyright, the
# author claims no rights in it, and anyone may use, copy, modify and
# distribute it for any purpose without restriction. The disclaimer
# above applies to it too.

# The answers to the last review the workflow posted: the comments after
# it by the pull request's author, given as $author, or by people with
# write access to the repository, each headed with who and when. Anyone
# else's comments, and bots', are left out: on a public repository,
# anyone can comment. Used by .github/workflows/review.yml (decision
# 0012).
#
# The author is named because GitHub's own token sees an organisation
# member whose membership is private as a CONTRIBUTOR, not a MEMBER.
(map(.user.login == "github-actions[bot]" and
  (.body | startswith("## Review by "))) | rindex(true)) as $i
| if $i == null then empty else
    .[$i + 1:][]
    | select(.user.type != "Bot" and (.user.login == $author or
        (.author_association | IN("OWNER", "MEMBER", "COLLABORATOR"))))
    | "### From \(.user.login), \(.created_at)\n\n\(.body)\n"
  end

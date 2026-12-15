#!/bin/sh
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

# comments.sh REPO PR OUT: every comment on pull request PR of REPO, as
# one JSON array in OUT, oldest first, through gh api. Twenty pages of a
# hundred at most: a pull request with more is refused, rather than
# checked on part of its comments, and a twenty-first page tells 2000
# from more. The pages are named with two digits, so that the glob
# keeps them in order. Run by review.yml's check job; tested in
# tests/review.sh.

set -eu

[ $# -eq 3 ] || {
  echo "usage: comments.sh repo pr out" >&2
  exit 2
}
dir=$(mktemp -d)
trap 'rm -f "$dir"/page-*.json; rmdir "$dir"' EXIT
page=1
while :
do
  f=$dir/page-$(printf '%02d' "$page").json
  gh api "repos/$1/issues/$2/comments?per_page=100&page=$page" >"$f"
  n=$(jq length "$f")
  if [ "$page" -eq 21 ]; then
    if [ "$n" -gt 0 ]; then
      echo "more than 2000 comments: too many to check" >&2
      exit 1
    fi
    break
  fi
  [ "$n" -eq 100 ] || break
  page=$((page + 1))
done
jq -s 'add // []' "$dir"/page-*.json >"$3"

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
#
# Tests for tools/check-licence, on scratch repositories.
#
# usage: sh tests/check-licence.sh
#
# SH names the shell that runs check-licence; sh by default.

set -u

top=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d) || exit 2
trap 'rm -rf "$tmp"' EXIT
trap 'exit 2' HUP INT TERM

n=0
failed=0

check() {
  desc=$1
  shift
  n=$((n + 1))
  if "$@" >/dev/null 2>&1; then
    echo "ok $n - $desc"
  else
    failed=$((failed + 1))
    echo "not ok $n - $desc"
  fi
}

# The header, as this repository's own files carry it.
sed -n 2,20p "$top/tools/check-licence" >"$tmp/header"

repo=$tmp/repo
git init -q "$repo"
cd "$repo" || exit 2
git config user.email test@example.org
git config user.name Test
cp "$top/LICENCE" LICENCE
for f in a.yml b.yaml c.jq d.txt
do
  cp "$tmp/header" "$f"
done
git add . && git commit -q -m headers

run() {
  ${SH:-sh} "$top/tools/check-licence" . >"$tmp/out" 2>&1
  echo $? >"$tmp/status"
}

run
check "files with the header pass" test "$(cat "$tmp/status")" = 0

for f in a.yml b.yaml c.jq
do
  echo 'name: x' >"$f"
  git add "$f"
  run
  check "a $f without the header is reported" grep -q "^$f: no licence header" "$tmp/out"
  check "and fails the check" test "$(cat "$tmp/status")" = 1
  git checkout -q HEAD -- "$f"
done

echo 'no header' >d.txt
git add d.txt
run
check "a .txt file is not a source file" test "$(cat "$tmp/status")" = 0

echo "1..$n"
[ "$failed" -eq 0 ]

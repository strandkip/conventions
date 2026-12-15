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
# Tests for tools/profile, in TAP. gh(1) is replaced by tests/profile/bin/gh,
# which records its arguments.

set -u

top=$(cd "$(dirname "$0")/.." && pwd)
profile=$top/tools/profile
data=$top/tests/profile/data
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "${tmp:?}"' EXIT
n=0
fail=0

ok()
{
  n=$((n + 1))
  if [ "$1" -eq 0 ]
  then
    echo "ok $n - $2"
  else
    echo "not ok $n - $2"
    fail=1
  fi
}

# same NAME EXPECTED ACTUAL
same()
{
  if [ "$2" = "$3" ]
  then
    ok 0 "$1"
  else
    ok 1 "$1"
    printf '# expected:\n%s\n# got:\n%s\n' "$2" "$3" | sed 's/^/# /'
  fi
}

cp "$data"/* "$tmp"/

got=$("$profile" render example "$tmp" table "$tmp/page.md")
same 'table' '# Profile

Before.

<!-- repos:begin -->
| Repository | What it does | State |
|---|---|---|
| [gamma](https://github.com/example/gamma) | Gamma, now. | Planning; no code yet |
| [alpha](https://github.com/example/alpha) | Alpha does one thing: well. | Live at https://alpha.example; latest release v2.0. For testing. |
| [beta](https://github.com/example/beta) | Beta \| piped | Working |
<!-- repos:end -->

After.' "$got"

got=$("$profile" render example "$tmp" agents "$tmp/page.md" |
  sed -n '/begin/,/end/p')
same 'agents' '<!-- repos:begin -->
- **gamma**: Gamma, now. State: Planning; no code yet.
  https://github.com/example/gamma
- **alpha**: alpha, for agents, with words enough to need wrapping onto
  a second line of the list. State: Live at https://alpha.example;
  latest release v2.0. For testing.
  https://github.com/example/alpha
- **beta**: Beta | piped. State: Working.
  https://github.com/example/beta
<!-- repos:end -->' "$got"

printf 'no markers\n' >"$tmp/bare.md"
"$profile" render example "$tmp" table "$tmp/bare.md" >/dev/null 2>&1
ok $((! $?)) 'a page without the markers is refused'

got=$("$profile" missing "$tmp")
same 'missing' 'beta' "$got"

GH_LOG=$tmp/gh.log PATH=$top/tests/profile/bin:$PATH \
  "$profile" sync example "$tmp" >/dev/null
# gamma keeps the homepage its about file does not mention, and
# hidden, already described, gets only its topic.
same 'sync' 'api -X PATCH repos/example/alpha -f description=Alpha does one thing: well. -f homepage=https://alpha.example
api -X PUT repos/example/alpha/topics -f names[]=dns -f names[]=state-live
api -X PATCH repos/example/gamma -f description=Gamma, now. -f homepage=https://old.example
api -X PUT repos/example/gamma/topics -f names[]=state-planning
api -X PUT repos/example/hidden/topics -f names[]=state-working' "$(cat "$tmp/gh.log")"

printf 'state: finished\n' >"$tmp/beta.about"
: >"$tmp/gh.log"
GH_LOG=$tmp/gh.log PATH=$top/tests/profile/bin:$PATH \
  "$profile" sync example "$tmp" >/dev/null 2>&1
ok $((! $?)) 'an unknown state fails'
grep -q 'repos/example/beta' "$tmp/gh.log"
ok $((! $?)) 'and nothing is set for it'

# fetch, against a stand-in for GitHub.
mkdir "$tmp/fetch" "$tmp/gh"
cp "$top"/tests/profile/fetch/* "$tmp/gh"/
GH_DATA=$tmp/gh GH_LOG=$tmp/gh.log PATH=$top/tests/profile/bin:$PATH \
  "$profile" fetch example "$tmp/fetch"
ok $? 'fetch'
same 'fetch leaves out archived and private repositories, and .github' \
  'alpha
beta' "$(cat "$tmp/fetch/repos")"
same 'fetch records description, homepage, topics and release' \
  'description	Alpha with a tab
homepage	
topics	dns state-new
release	v1.0' "$(cat "$tmp/fetch/alpha.gh")"
same 'and an empty description and no release' \
  'description	
homepage	https://beta.example
topics	' "$(cat "$tmp/fetch/beta.gh")"
same 'fetch keeps an about file' 'state: working' \
  "$(cat "$tmp/fetch/alpha.about")"
if [ -e "$tmp/fetch/beta.about" ] || [ -e "$tmp/fetch/beta.rel" ]
then
  ok 1 'and leaves nothing behind for a 404'
else
  ok 0 'and leaves nothing behind for a 404'
fi

# Any failure but a 404 stops fetch, rather than letting an outage
# turn a repository's entry back into its defaults.
rm "$tmp/gh/repos_example_beta_contents_.github_about.404"
: >"$tmp/gh/repos_example_beta_contents_.github_about.500"
GH_DATA=$tmp/gh GH_LOG=$tmp/gh.log PATH=$top/tests/profile/bin:$PATH \
  "$profile" fetch example "$tmp/fetch2" 2>/dev/null
ok $((! $?)) 'fetch fails on any other error'

# An empty .gh file must not swallow the about file after it.
mkdir "$tmp/empty"
printf 'delta\n' >"$tmp/empty/repos"
: >"$tmp/empty/delta.gh"
printf 'description: Delta.\nstate: working\n' >"$tmp/empty/delta.about"
printf '<!-- repos:begin -->\n<!-- repos:end -->\n' >"$tmp/empty/page.md"
got=$("$profile" render example "$tmp/empty" table "$tmp/empty/page.md" |
  grep delta)
same 'an empty .gh file' \
  '| [delta](https://github.com/example/delta) | Delta. | Working |' "$got"

echo "1..$n"
exit $fail

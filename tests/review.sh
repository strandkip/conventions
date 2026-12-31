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
# Tests for tools/review, against a stand-in for curl that records what
# it was given and answers as an OpenAI-compatible API would.
#
# usage: sh tests/review.sh
#
# SH names the shell that runs tools/review; sh by default.

set -u

top=$(cd "$(dirname "$0")/.." && pwd)
review=$top/tools/review
tmp=$(mktemp -d) || exit 2
trap 'rm -rf "$tmp"' EXIT
trap 'exit 2' HUP INT TERM

n=0
failed=0

ok() {
  n=$((n + 1))
  echo "ok $n - $1"
}

not_ok() {
  n=$((n + 1))
  failed=$((failed + 1))
  echo "not ok $n - $1"
}

check() {
  desc=$1
  shift
  if "$@" >/dev/null 2>&1; then
    ok "$desc"
  else
    not_ok "$desc"
  fi
}

# The stand-in for curl. It saves its arguments one to a line, the
# config from its standard input and the request body, writes the
# answer in $STUB_ANSWER (or $STUB_ANSWER.N on its Nth call, where
# there is one) to the -o file, and prints a status: the Nth
# word of $STUB_STATUS on its Nth call, or the last.
mkdir "$tmp/bin"
cat >"$tmp/bin/curl" <<'STUB'
#!/bin/sh
: >"$STUB_DIR/args"
for a
do
  printf '%s\n' "$a" >>"$STUB_DIR/args"
done
cat >"$STUB_DIR/config"
out=
while [ $# -gt 0 ]
do
  case $1 in
    -o)
      out=$2
      shift
      ;;

    @*)
      cp "${1#@}" "$STUB_DIR/request"
      ;;
  esac
  shift
done
calls=$(($(cat "$STUB_DIR/calls" 2>/dev/null || echo 0) + 1))
echo "$calls" >"$STUB_DIR/calls"
if [ -f "$STUB_ANSWER.$calls" ]; then
  cp "$STUB_ANSWER.$calls" "$out"
else
  cp "$STUB_ANSWER" "$out"
fi
set -- ${STUB_STATUS:-200}
while [ $# -gt 1 ] && [ "$calls" -gt 1 ]
do
  shift
  calls=$((calls - 1))
done
# "fail" stands for a connection that could not be made.
[ "$1" = fail ] && exit 7
printf '%s' "$1"
STUB
chmod +x "$tmp/bin/curl"
PATH=$tmp/bin:$PATH
STUB_DIR=$tmp
export PATH STUB_DIR

# answer TEXT [FINISH]: a streamed answer, in two pieces, with the
# usage in a chunk of its own, as OpenAI's API sends it.
answer() {
  {
    jq -cn --arg c "${1%"${1#?????}"}" \
      '{choices: [{delta: {role: "assistant", content: $c}}]}' |
      sed 's/^/data: /'
    echo
    jq -cn --arg c "${1#?????}" --arg f "${2:-stop}" \
      '{choices: [{delta: {content: $c}, finish_reason: $f}]}' |
      sed 's/^/data: /'
    echo
    echo 'data: {"choices": [], "usage": {"prompt_tokens": 1234, "completion_tokens": 56}}'
    echo
    echo 'data: [DONE]'
  } >"$tmp/answer"
}

# whole TEXT: the same answer, not streamed.
whole() {
  jq -n --arg c "$1" \
    '{choices: [{message: {role: "assistant", content: $c},
      finish_reason: "stop"}], usage: {prompt_tokens: 99, completion_tokens: 9}}' \
    >"$tmp/answer"
}
STUB_ANSWER=$tmp/answer
export STUB_ANSWER

# A repository to review: AGENTS.md and a script, then a change.
repo=$tmp/repo
git init -q "$repo"
cd "$repo" || exit 2
git config user.email test@example.org
git config user.name Test
printf '# test\n\nAGENTS-MARKER: be careful.\n' >AGENTS.md
printf '#!/bin/sh\necho one\n' >script
git add . && git commit -q -m base
base=$(git rev-parse HEAD)
printf '#!/bin/sh\necho one\necho CHANGED-LINE\n' >script
printf '\000\001\002binary' >blob
git add . && git commit -q -m head

# run [option...]: run review with the options given, the key in $key,
# the title and body in $title and $body, and the stand-in answering
# with HTTP status $http. Not set with prefix assignments, which
# OpenBSD's sh keeps after a call to a function.
key=sekrit-key
title=
body=
http=200
# A whole-tree run, with -a first, is given no base.
run() {
  rm -f "$tmp/args" "$tmp/config" "$tmp/request" "$tmp/out" "$tmp/calls"
  b="-b $base"
  [ "${1:-}" = -a ] && b=
  # Split on purpose: one option and its value, or nothing.
  # shellcheck disable=SC2086
  REVIEW_API_KEY=$key PR_TITLE=$title PR_BODY=$body STUB_STATUS=$http \
    ${SH:-sh} "$review" $b -c "$top" -o "$tmp/out" -w 0 "$@" \
    >"$tmp/stdout" 2>"$tmp/stderr"
  echo $? >"$tmp/status"
}

status_is() {
  [ "$(cat "$tmp/status")" = "$1" ]
}

answer "1. **bug** at \`script:3\`: REVIEW-MARKER"
title=TITLE-MARKER
body=BODY-MARKER
run
title=
body=
check "a review exits 0" status_is 0
check "the review is headed with the model" grep -q '^## Review by lumo-max$' "$tmp/out"
check "the review holds the model's answer" grep -q REVIEW-MARKER "$tmp/out"
check "the review counts the tokens" grep -q '1234 tokens in, 56 out' "$tmp/out"
check "the API is asked at the Lumo URL" \
  grep -qx 'https://lumo-api.proton.me/v1/chat/completions' "$tmp/args"
check "the key goes to curl on its standard input" \
  grep -q 'Bearer sekrit-key' "$tmp/config"
check "the key is not on curl's command line" \
  sh -c "! grep -q sekrit '$tmp/args'"
check "the model is lumo-max" \
  jq -e '.model == "lumo-max"' "$tmp/request"
check "the brief is the system message" \
  jq -e '.messages[0].role == "system" and (.messages[0].content | contains("independent reviewer"))' "$tmp/request"
check "the conventions are sent" \
  jq -e '.messages[1].content | contains("# Strandkip conventions")' "$tmp/request"
check "the decisions index is sent" \
  jq -e '.messages[1].content | contains("# Decision records")' "$tmp/request"
check "AGENTS.md is sent" \
  jq -e '.messages[1].content | contains("AGENTS-MARKER")' "$tmp/request"
check "the title and description are sent" \
  jq -e '.messages[1].content | contains("TITLE-MARKER") and contains("BODY-MARKER")' "$tmp/request"
check "the diff is sent" \
  jq -e '.messages[1].content | contains("+echo CHANGED-LINE")' "$tmp/request"
check "the whole changed file is sent" \
  jq -e '.messages[1].content | contains("The whole of script")' "$tmp/request"
check "a binary file is not sent whole" \
  jq -e '.messages[1].content | contains("The whole of blob") | not' "$tmp/request"
check "max_tokens is 16000 by default" \
  jq -e '.max_tokens == 16000' "$tmp/request"
check "the answer is asked for as a stream, with the usage" \
  jq -e '.stream == true and .stream_options.include_usage == true' "$tmp/request"
# shellcheck disable=SC2016
check "a streamed answer is put back together" \
  grep -q '^1\. \*\*bug\*\* at `script:3`: REVIEW-MARKER$' "$tmp/out"
check "the API is asked once" test "$(cat "$tmp/calls")" -eq 1

run -m other-model -u https://api.example.org/v1/ -t 100
check "-m names the model" jq -e '.model == "other-model"' "$tmp/request"
check "-u names the API, without a doubled slash" \
  grep -qx 'https://api.example.org/v1/chat/completions' "$tmp/args"
check "-t sets max_tokens" jq -e '.max_tokens == 100' "$tmp/request"
check "-m names the model in the heading" grep -q '^## Review by other-model$' "$tmp/out"

# A budget too small for the whole diff.
i=0
: >big
while [ $i -lt 2000 ]
do
  echo "line $i of a long file" >>big
  i=$((i + 1))
done
git add big && git commit -q -m big
ctx=$(cat "$top/CONVENTIONS.md" "$top/decisions/README.md" AGENTS.md | wc -c)
run -s $((ctx + 5000))
check "a cut diff still gives a review" status_is 0
check "a cut diff is marked in what is sent" \
  jq -e '.messages[1].content | contains("[The diff was cut here")' "$tmp/request"
check "a cut diff is noted in the review" grep -q 'end of it was cut' "$tmp/out"
check "no whole file is sent with a cut diff" \
  jq -e '.messages[1].content | contains("The whole of") | not' "$tmp/request"
check "what is sent stays near the budget" \
  test "$(jq -r '.messages[1].content' "$tmp/request" | wc -c)" -le $((ctx + 5000 + 400))

run -s $((ctx + 500))
check "a budget with no room for the diff is refused" status_is 2

key=
run
key=sekrit-key
check "no key is refused" status_is 2
check "no key, no request" test ! -f "$tmp/args"

key='bad"key'
run
check "a key with a double quote is refused" status_is 2
key='bad\key'
run
check "a key with a backslash is refused" status_is 2
key=sekrit-key

run -u http://api.example.org/v1
check "an API over plain http is refused" status_is 2
check "plain http, no request" test ! -f "$tmp/args"

run -s lots
check "a budget that is not a number is refused" status_is 2

run -b no-such-commit
check "an unknown base is refused" status_is 2

echo '{"error": {"message": "invalid key"}}' >"$tmp/answer"
http=401
run
http=200
check "an API error exits 1" status_is 1
check "an API error is explained, naming the API" \
  grep -q 'lumo-max at https://lumo-api.proton.me/v1/chat/completions answered 401: invalid key' "$tmp/stderr"
check "an API error writes no review" test ! -f "$tmp/out"

echo '{"choices": [{"message": {"content": ""}}]}' >"$tmp/answer"
run
check "an empty answer exits 1" status_is 1
check "an empty answer is not asked again" test "$(cat "$tmp/calls")" -eq 1

printf 'data: {"choices": [{"delta": {"content": null, "reasoning": "hmm"}, "finish_reason": "length"}]}\n\ndata: [DONE]\n' >"$tmp/answer"
run
check "an answer that is all reasoning exits 1" status_is 1
check "an answer that is all reasoning says to give more tokens" \
  grep -q 'length limit before the review began' "$tmp/stderr"

whole WHOLE-MARKER
run
check "an answer that is not streamed is taken too" \
  grep -q WHOLE-MARKER "$tmp/out"
check "its tokens are counted" grep -q '99 tokens in, 9 out' "$tmp/out"

answer 'WORKING-MARKER, and `=== FINDINGS ===` comes next.

=== FINDINGS ===
1. DRAFT-MARKER

=== FINDINGS ===

1. FOUND-MARKER'
run
check "the findings are posted" grep -q '^1\. FOUND-MARKER$' "$tmp/out"
check "the working before them is not" \
  sh -c '! grep -Eq "WORKING|DRAFT|===" "$1"' - "$tmp/out"
check "findings set apart are not folded up" \
  sh -c '! grep -q "<details>" "$1"' - "$tmp/out"

answer 'WORKING-MARKER and no more' length
run
check "working with no findings line is folded up" \
  grep -q '^<details>$' "$tmp/out"
check "but is not lost" grep -q WORKING-MARKER "$tmp/out"
check "and the fold is closed before the footer" \
  awk '/^<\/details>$/ { shut = 1 } /^_An automated/ { exit !shut }' "$tmp/out"
answer 'WORKING-MARKER

=== FINDINGS ===
' length
run
check "a line with nothing after it counts as none" \
  grep -q WORKING-MARKER "$tmp/out"

answer RETRY-MARKER
http='504 503 200'
run
check "a gateway's 5xx is tried again" status_is 0
check "the third time is a charm" test "$(cat "$tmp/calls")" -eq 3
check "the review from the try that worked is kept" grep -q RETRY-MARKER "$tmp/out"
check "each retry is said" test "$(grep -c 'trying again' "$tmp/stderr")" -eq 2
http='429 504 502 200'
run
check "three failures in a row are the end" status_is 1
check "nothing is asked a fourth time" test "$(cat "$tmp/calls")" -eq 3
check "the last failure is explained" grep -q 'answered 502' "$tmp/stderr"
http='400 200'
run
check "a 400 is not tried again" status_is 1
check "a 400 is asked once" test "$(cat "$tmp/calls")" -eq 1
http=200
printf 'data: {"choices": [{"delta": {"content": "half"}}]}\n\ndata: {"error": {"message": "overloaded"}}\n\n' >"$tmp/answer"
run
check "a stream that breaks off is tried again, and again fails" status_is 1
check "a broken stream is explained" grep -q 'broke off: overloaded' "$tmp/stderr"

printf 'data: {"choices": [{"delta": {"content": "HALF-MARKER"}}]}\n\n' >"$tmp/answer"
run
check "a stream that stops short, with no end, is not taken" status_is 1
check "a stream that stops short is asked three times" \
  test "$(cat "$tmp/calls")" -eq 3
check "a stream that stops short is explained" \
  grep -q 'broke off before its end' "$tmp/stderr"
check "half a review is not written" test ! -s "$tmp/out"

answer GOOD-MARKER
mv "$tmp/answer" "$tmp/answer.2"
printf 'data: {"choices": [{"delta": {"content": "HALF-MARKER"}}]}\n\n' >"$tmp/answer"
run
rm -f "$tmp/answer.2"
check "a broken stream, then a good one, is a review" status_is 0
check "the review is the second try's" grep -q GOOD-MARKER "$tmp/out"
lacks() {
  ! grep -q "$1" "$2"
}
check "nothing of the broken try is kept" lacks HALF-MARKER "$tmp/out"
check "the tokens are the second try's" grep -q '1234 tokens in, 56 out' "$tmp/out"

http=fail
run
check "an API that cannot be reached is named" \
  grep -q 'could not reach lumo-max at ' "$tmp/stderr"
http=200

run -w soon
check "a wait that is not a number is refused" status_is 2

answer "Half a review" length
run
check "a review cut at its length limit is noted" \
  grep -q 'reached its length limit' "$tmp/out"

answer "unused"
run -b HEAD
check "nothing to review exits 0" status_is 0
check "nothing to review writes nothing" test ! -f "$tmp/out"
check "nothing to review asks nothing" test ! -f "$tmp/args"

# Workflows that a changed workflow calls, on a branch of their own.
git checkout -q -b calls
mkdir -p .github/workflows
printf 'name: local\n# LOCAL-WF-MARKER\n' >.github/workflows/local.yml
printf 'OUTSIDE-MARKER\n' >outside.yml
git add .github outside.yml && git commit -q -m local
callbase=$(git rev-parse HEAD)
cat >.github/workflows/caller.yml <<'EOF'
jobs:
  a:
    uses: strandkip/conventions/.github/workflows/review.yml@main
  b:
    uses: "./.github/workflows/local.yml"
  c:
    - uses: actions/checkout@v4
  d:
    uses: ./outside.yml
  e:
    uses: strandkip/conventions/.github/workflows/../../tools/review@main
EOF
git add .github && git commit -q -m caller
git checkout -q -
answer "unused"
run -b "$callbase" -h calls
check "a change that calls workflows gives a review" status_is 0
check "a called workflow in strandkip/conventions is sent" \
  jq -e '.messages[1].content | contains("github.event.label.name == '"'review'"'")' "$tmp/request"
check "it says where it came from and how it was called" \
  jq -e '.messages[1].content | contains("which this change calls as strandkip/conventions/.github/workflows/review.yml@main")' "$tmp/request"
check "a called workflow in the repository is sent" \
  jq -e '.messages[1].content | contains("LOCAL-WF-MARKER")' "$tmp/request"
check "nothing outside .github/workflows is sent as called" \
  jq -e '.messages[1].content | contains("OUTSIDE-MARKER") | not' "$tmp/request"
check "a called path with .. is not followed" \
  jq -e '.messages[1].content | contains("has a character it cannot have") | not' "$tmp/request"
ctx=$(cat "$top/CONVENTIONS.md" "$top/decisions/README.md" AGENTS.md | wc -c)
dsz=$(git diff --unified=10 "$callbase...calls" | wc -c)
run -b "$callbase" -h calls -s $((ctx + dsz + 2000))
check "a called workflow too big for the budget is not sent" \
  jq -e '.messages[1].content | contains("github.event.label.name == '"'review'"'") | not' "$tmp/request"
check "a smaller one still is" \
  jq -e '.messages[1].content | contains("LOCAL-WF-MARKER")' "$tmp/request"
check "the review says one was left out" \
  grep -q '1 workflow(s) that the change calls did not fit' "$tmp/out"
mkdir -p "$tmp/conv2/decisions" "$tmp/conv2/review"
cp "$top/CONVENTIONS.md" "$tmp/conv2/"
cp "$top/decisions/README.md" "$tmp/conv2/decisions/"
cp "$top/review/brief.md" "$tmp/conv2/review/"
run -b "$callbase" -h calls -c "$tmp/conv2"
check "a called workflow missing from the conventions copy is skipped" status_is 0
check "and nothing is sent for it" \
  jq -e '.messages[1].content | contains("which this change calls as strandkip") | not' "$tmp/request"
run -h calls
check "a called workflow that the change adds is sent whole, not as called" \
  jq -e '.messages[1].content | contains("The whole of .github/workflows/local.yml") and (contains("local.yml, at calls, which") | not)' "$tmp/request"
check "the branch's own workflows are gone from the main line" test ! -d .github

# The whole tree, with -a.
mkdir sub
echo 'SUB-A-MARKER' >sub/a.txt
echo 'SUB-LOCK-MARKER' >sub/b.lock
git add sub && git commit -q -m sub
answer "1. **gap** at \`script:2\`: TREE-MARKER"
run -a
check "a whole-tree review exits 0" status_is 0
check "a whole-tree review says so in its heading" \
  grep -q '^## Whole-repository review by lumo-max$' "$tmp/out"
check "a whole-tree review holds the model's answer" grep -q TREE-MARKER "$tmp/out"
check "a whole-tree review has its own brief" \
  jq -e '.messages[0].content | contains("as it stands, not a change")' "$tmp/request"
check "a whole-tree review sends the files" \
  jq -e '.messages[1].content | contains("echo CHANGED-LINE") and contains("SUB-A-MARKER") and contains("line 1999 of")' "$tmp/request"
check "a whole-tree review sends no binary file" \
  jq -e '.messages[1].content | contains("===== blob =====") | not' "$tmp/request"
check "a whole-tree review sends no diff" \
  jq -e '.messages[1].content | contains("The diff,") | not' "$tmp/request"
check "a whole-tree review sends AGENTS.md once" \
  test "$(jq -r '.messages[1].content' "$tmp/request" | grep -c AGENTS-MARKER)" -eq 1

run -a sub
check "paths limit a whole-tree review" \
  jq -e '.messages[1].content | contains("SUB-A-MARKER") and (contains("echo CHANGED-LINE") | not)' "$tmp/request"
check "paths are named in the footer" grep -q '(sub) by lumo-max' "$tmp/out"

run -a -x '*.lock' -x 'big'
check "-x leaves out what matches" \
  jq -e '.messages[1].content | (contains("SUB-LOCK-MARKER") or contains("line 1999 of")) | not' "$tmp/request"
check "-x leaves in what does not match" \
  jq -e '.messages[1].content | contains("SUB-A-MARKER")' "$tmp/request"

run -a -x 'sub/*'
check "a -x pattern's star crosses slashes" \
  jq -e '.messages[1].content | (contains("SUB-A-MARKER") or contains("SUB-LOCK-MARKER")) | not' "$tmp/request"

run -a -s $((ctx + 5000))
check "a whole tree too big for the budget still gives a review" status_is 0
check "files left out are not sent" \
  jq -e '.messages[1].content | contains("line 1999 of") | not' "$tmp/request"
# shellcheck disable=SC2016
check "files left out are named in the review" grep -q 'Left out, for want of room or unreadable.*`big`' "$tmp/out"
check "files that fit are still sent" \
  jq -e '.messages[1].content | contains("SUB-A-MARKER")' "$tmp/request"
check "what is sent stays within the budget" \
  test "$(jq -r '.messages[1].content' "$tmp/request" | wc -c)" -le $((ctx + 5000))

run -a no-such-path
check "a whole tree with nothing in it exits 0" status_is 0
check "a whole tree with nothing in it asks nothing" test ! -f "$tmp/args"

run -x '*.lock'
check "-x without -a is refused" status_is 2
run sub
check "paths without -a are refused" status_is 2

# Without run, which gives no -b with -a.
REVIEW_API_KEY=$key ${SH:-sh} "$review" -a -b "$base" -c "$top" \
  -o "$tmp/out" >/dev/null 2>&1
check "-b with -a is refused" test $? -eq 2

# Checking the answers to a review (decision 0012). The review saw the
# repository as it is now; a fix follows it.
reviewed=$(git rev-parse --short HEAD)
# shellcheck disable=SC2016
printf '## Review by lumo-max\n\n1. **bug** at `script:3`: FIRST-MARKER\n\n---\n\n_An automated review of %s...%s by lumo-max._\n' \
  "$(git rev-parse --short "$base")" "$reviewed" >"$tmp/first"
printf '1. Fixed: ANSWER-MARKER\n' >"$tmp/answers"
printf '#!/bin/sh\necho one\necho FIX-MARKER\n' >script
git add script && git commit -q -m fix

# shellcheck disable=SC2016
table='| # | Verdict | Grade | Why |
| --- | --- | --- | --- |
| 1 | agreed | | `script:3` is right now. |'
answer "$table

Consensus: yes"
run -R "$tmp/first" -A "$tmp/answers"
check "a check exits 0" status_is 0
check "a check is headed as a second look" \
  grep -q '^## Second look by lumo-max$' "$tmp/out"
check "a check uses its own brief" \
  jq -e '.messages[0].content | contains("monitoring pilot")' "$tmp/request"
check "a check sends the review" \
  jq -e '.messages[1].content | contains("FIRST-MARKER")' "$tmp/request"
check "a check sends the answers" \
  jq -e '.messages[1].content | contains("ANSWER-MARKER")' "$tmp/request"
# shellcheck disable=SC2016
check "a check sends what changed since the review" \
  jq -e --arg h "What changed since your review, $reviewed..HEAD" \
  '.messages[1].content | contains($h) and contains("+echo FIX-MARKER")' "$tmp/request"
# shellcheck disable=SC2016
check "a check sends the whole diff too" \
  jq -e --arg h "The diff, $base...HEAD" '.messages[1].content | contains($h)' \
  "$tmp/request"
check "agreement on every row is consensus" \
  grep -qx '\*\*Consensus:\*\* yes' "$tmp/out"
check "the model's own consensus line is not repeated" \
  test "$(grep -ci 'consensus: *yes' "$tmp/out")" -eq 0
check "a check says what consensus does not mean" \
  grep -q 'not that the change is right' "$tmp/out"

answer "$table
| 2 | **disputed** | risk | Still wrong. |

Consensus: yes"
run -R "$tmp/first" -A "$tmp/answers"
check "a disputed row is no consensus, whatever the last line says" \
  grep -qx '\*\*Consensus:\*\* no' "$tmp/out"
answer "$table
| 2 | not fixed | risk | The test passes without it. |

Consensus: yes"
run -R "$tmp/first" -A "$tmp/answers"
check "a row not fixed is no consensus" grep -qx '\*\*Consensus:\*\* no' "$tmp/out"
answer "$table
| 3 | new | unsafe | The fix broke something. |

Consensus: yes"
run -R "$tmp/first" -A "$tmp/answers"
check "a new finding is no consensus" grep -qx '\*\*Consensus:\*\* no' "$tmp/out"
answer "$table"
run -R "$tmp/first" -A "$tmp/answers"
check "no consensus line is no consensus" grep -qx '\*\*Consensus:\*\* no' "$tmp/out"
answer "$table

**Consensus: no**"
run -R "$tmp/first" -A "$tmp/answers"
check "the model saying no is no consensus" grep -qx '\*\*Consensus:\*\* no' "$tmp/out"

answer "$table

Consensus: yes"
run -R "$tmp/first"
check "-R without -A is refused" status_is 2
run -A "$tmp/answers"
check "-A without -R is refused" status_is 2
: >"$tmp/empty"
run -R "$tmp/first" -A "$tmp/empty"
check "empty answers are refused" status_is 2
run -a -R "$tmp/first" -A "$tmp/answers"
check "-a with -R is refused" status_is 2
sed 's/automated review of/review of/' "$tmp/first" >"$tmp/first2"
run -R "$tmp/first2" -A "$tmp/answers"
check "a review that names no commits is still checked" status_is 0
check "without its commits, nothing is sent as changed since" \
  jq -e '.messages[1].content | contains("What changed since") | not' "$tmp/request"

# Picking the review and its answers out of a pull request's comments,
# as review.yml does, with review/review.jq and review/answers.jq.
bot='"user": {"login": "github-actions[bot]", "type": "Bot"}, "author_association": "NONE"'
joe='"user": {"login": "maint", "type": "User"}, "author_association": "MEMBER"'
cat >"$tmp/comments.json" <<JSON
[{$joe, "created_at": "t0", "body": "EARLY-MARKER"},
 {$bot, "created_at": "t1", "body": "## Review by lumo-max\n\nOLD-REVIEW"},
 {$joe, "created_at": "t2", "body": "OLD-ANSWER"},
 {$bot, "created_at": "t3", "body": "## Review by lumo-max\n\nNEW-REVIEW"},
 {"user": {"login": "passer-by", "type": "User"}, "author_association": "NONE",
  "created_at": "t4", "body": "STRANGER-MARKER"},
 {"user": {"login": "x", "type": "User"}, "author_association": "CONTRIBUTOR",
  "created_at": "t5", "body": "CONTRIBUTOR-MARKER"},
 {"user": {"login": "helper[bot]", "type": "Bot"}, "author_association": "MEMBER",
  "created_at": "t6", "body": "OTHER-BOT-MARKER"},
 {$joe, "created_at": "t7", "body": "ANSWER-ONE"},
 {"user": {"login": "owner", "type": "User"}, "author_association": "OWNER",
  "created_at": "t8", "body": "ANSWER-TWO"},
 {"user": {"login": "pr-author", "type": "User"}, "author_association": "CONTRIBUTOR",
  "created_at": "t8a", "body": "AUTHOR-ANSWER"},
 {$bot, "created_at": "t9", "body": "## Second look by lumo-max\n\nLOOK"}]
JSON
jq -r -f "$top/review/review.jq" "$tmp/comments.json" >"$tmp/picked"
check "the last review is the one checked" grep -q NEW-REVIEW "$tmp/picked"
check "an earlier review is not" lacks OLD-REVIEW "$tmp/picked"
jq -r --arg author pr-author -f "$top/review/answers.jq" "$tmp/comments.json" >"$tmp/picked"
check "a member's answer after the review is taken" grep -q ANSWER-ONE "$tmp/picked"
check "an owner's answer is taken" grep -q ANSWER-TWO "$tmp/picked"
check "the pull request's author's answer is taken, whatever GitHub calls them" \
  grep -q AUTHOR-ANSWER "$tmp/picked"
check "answers say who and when" grep -q '^### From maint, t7$' "$tmp/picked"
check "answers to an earlier review are not taken" lacks OLD-ANSWER "$tmp/picked"
check "comments before the review are not taken" lacks EARLY-MARKER "$tmp/picked"
check "a stranger's comment is not taken" lacks STRANGER-MARKER "$tmp/picked"
check "a contributor's comment is not taken" lacks CONTRIBUTOR-MARKER "$tmp/picked"
check "a bot's comment is not taken" lacks OTHER-BOT-MARKER "$tmp/picked"
check "the second look is not taken" lacks LOOK "$tmp/picked"

printf '[{%s, "created_at": "t0", "body": "no review here"}]\n' "$joe" \
  >"$tmp/comments.json"
jq -r -f "$top/review/review.jq" "$tmp/comments.json" >"$tmp/picked"
check "with no review, no review is picked" test ! -s "$tmp/picked"
jq -r --arg author pr-author -f "$top/review/answers.jq" "$tmp/comments.json" >"$tmp/picked"
check "with no review, no answers are picked" test ! -s "$tmp/picked"
printf '[{%s, "created_at": "t0", "body": "## Review by lumo-max\\n\\nR"}]\n' "$bot" \
  >"$tmp/comments.json"
jq -r --arg author pr-author -f "$top/review/answers.jq" "$tmp/comments.json" >"$tmp/picked"
check "a review not yet answered has no answers" test ! -s "$tmp/picked"
jq -r -f "$top/review/review.jq" "$tmp/comments.json" >"$tmp/picked"
check "a review not yet answered is still found" grep -q '^R$' "$tmp/picked"
echo '[]' >"$tmp/comments.json"
check "no comments at all is no error" jq -r --arg author pr-author -f "$top/review/answers.jq" "$tmp/comments.json"

# review/comments.sh, against a stand-in for gh that serves $TOTAL
# comments numbered from 0, a hundred to a page.
cat >"$tmp/bin/gh" <<'STUB'
#!/bin/sh
p=${2##*page=}
s=$(((p - 1) * 100))
r=$((TOTAL - s))
[ "$r" -lt 0 ] && r=0
[ "$r" -gt 100 ] && r=100
jq -n --argjson r "$r" --argjson s "$s" '[range($r) | {n: (. + $s)}]'
STUB
chmod +x "$tmp/bin/gh"
# pages TOTAL: fetch them; true if all came, in order.
pages() {
  TOTAL=$1 ${SH:-sh} "$top/review/comments.sh" o/r 1 "$tmp/all.json" \
    2>"$tmp/stderr" &&
    jq -e --argjson t "$1" '[.[].n] == [range($t)]' "$tmp/all.json"
}
check "no comments is an empty list" pages 0
check "one page of comments" pages 99
check "a full page and an empty one" pages 100
check "ten pages and more stay in order" pages 1050
check "exactly 2000 comments are taken" pages 2000
# shellcheck disable=SC2016
check "more than 2000 are refused" sh -c '! TOTAL=2001 ${SH:-sh} "$1" o/r 1 "$2" 2>"$3"' _ \
  "$top/review/comments.sh" "$tmp/all.json" "$tmp/stderr"
check "and say why" grep -q 'more than 2000' "$tmp/stderr"
rm "$tmp/bin/gh"

echo "1..$n"
[ "$failed" -eq 0 ]

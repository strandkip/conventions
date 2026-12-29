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
# profile: keep each repository's description and topics, and the
# Tests for tools/deploy-token, in TAP. gh(1) and curl(1) are replaced
# by those in tests/deploy-token/bin, which log what would change.

set -u

top=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "${tmp:?}"' EXIT
STATE=$tmp
DEPLOY_TOKEN_WAIT=0
export STATE DEPLOY_TOKEN_WAIT
unset CLOUDFLARE_ACCOUNT_ID
PATH=$top/tests/deploy-token/bin:$PATH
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
    printf 'expected:\n%s\ngot:\n%s\n' "$2" "$3" | sed 's/^/# /'
  fi
}

# fresh: a repository set up by hand, with the old secrets still there.
fresh()
{
  echo '{"name": "production",
    "deployment_branch_policy": {"custom_branch_policies": true}}' \
    >"$tmp/env"
  echo '{"id": 1, "name": "main", "type": "branch"}' >"$tmp/rules"
  echo '{"name": "CLOUDFLARE_API_TOKEN"}, {"name": "CLOUDFLARE_ACCOUNT_ID"},
    {"name": "OTHER"}' >"$tmp/secrets"
  echo abc >"$tmp/head"
  echo 1 >"$tmp/attempt"
  echo success >"$tmp/conclusion"
  echo success >"$tmp/job"
  : >"$tmp/log"
  : >"$tmp/args"
}

# run ARG ...: with the token on standard input; sets status.
run()
{
  echo "${maker:-maker-secret}" |
    ${SH:-sh} "$top/tools/deploy-token" "$@" >"$tmp/out" 2>&1
  status=$?
}

alpha='cf POST accounts/acc0/tokens {"name":"alpha production deploy","policies":[{"effect":"allow","permission_groups":[{"id":"a1"}],"resources":{"com.cloudflare.api.account.acc0":{"com.cloudflare.edge.worker.script.7a9":"*"}}}]}
gh secret set CLOUDFLARE_API_TOKEN -R strandkip/alpha --env production = deploy-secret
gh secret set CLOUDFLARE_ACCOUNT_ID -R strandkip/alpha --env production = acc0
gh api -X POST repos/strandkip/alpha/actions/runs/7/rerun'
gone='gh secret delete CLOUDFLARE_API_TOKEN -R strandkip/alpha
gh secret delete CLOUDFLARE_ACCOUNT_ID -R strandkip/alpha
cf DELETE accounts/acc0/tokens/01d '
self='cf DELETE accounts/acc0/tokens/5e1f '

fresh
run alpha
ok "$status" 'a repository whose environment is ready'
same 'gets a token for its Worker alone, deploys, then loses the old ones' \
  "$alpha
$gone
$self" "$(cat "$tmp/log")"
grep -q secret "$tmp/args"
ok $((! $?)) 'no token is an argument'
grep -q -e maker-secret -e deploy-secret "$tmp/out"
ok $((! $?)) 'nor printed'

fresh
: >"$tmp/env"
: >"$tmp/rules"
: >"$tmp/secrets"
run beta+d1+r2
ok "$status" 'a repository with no environment'
same 'gets one limited to main, and a token for D1 and R2 too' \
  'gh api -X PUT repos/strandkip/beta/environments/production -F deployment_branch_policy[protected_branches]=false -F deployment_branch_policy[custom_branch_policies]=true
gh api -X POST repos/strandkip/beta/environments/production/deployment-branch-policies -f name=main -f type=branch
cf POST accounts/acc0/tokens {"name":"beta production deploy","policies":[{"effect":"allow","permission_groups":[{"id":"a1"}],"resources":{"com.cloudflare.api.account.acc0":{"com.cloudflare.edge.worker.script.7b9":"*"}}},{"effect":"allow","permission_groups":[{"id":"a2"}],"resources":{"com.cloudflare.api.account.acc0":"*"}},{"effect":"allow","permission_groups":[{"id":"a3"}],"resources":{"com.cloudflare.api.account.acc0":"*"}}]}
gh secret set CLOUDFLARE_API_TOKEN -R strandkip/beta --env production = deploy-secret
gh secret set CLOUDFLARE_ACCOUNT_ID -R strandkip/beta --env production = acc0
gh api -X POST repos/strandkip/beta/actions/runs/7/rerun
'"$self" "$(cat "$tmp/log")"

fresh
echo failure >"$tmp/conclusion"
run alpha
ok $((! status)) 'a deploy that fails is a failure'
same 'and nothing old is deleted' "$alpha" "$(cat "$tmp/log")"

fresh
echo skipped >"$tmp/job"
run alpha
ok $((! status)) 'so is a CI run that does not deploy'
same 'and nothing old is deleted then either' "$alpha" "$(cat "$tmp/log")"

# refused NAME ARG: fails, having changed nothing.
refused()
{
  run "$2"
  ok $((! status)) "$1"
  same 'and nothing is changed' '' "$(cat "$tmp/log")"
}

fresh
echo def >"$tmp/head"
refused 'main newer than its last CI run is refused' alpha

fresh
echo '{"name": "main", "type": "branch"}, {"name": "x", "type": "branch"}' \
  >"$tmp/rules"
refused 'an environment open to another branch is refused' alpha

fresh
echo '{"name": "main", "type": "tag"}' >"$tmp/rules"
refused 'and one open to a tag called main' alpha

fresh
refused 'a repository with no Worker is refused' gamma

fresh
maker=wrong
refused 'a token Cloudflare does not know is refused' alpha
grep -q 'Invalid API Token' "$tmp/out"
ok $? 'with its reason'
maker=

fresh
for bad in '' 'a/b' alpha+kv +d1
do
  run "$bad"
  [ "$status" -eq 2 ]
  ok $? "\"$bad\" is a usage error"
done

echo "1..$n"
exit "$fail"

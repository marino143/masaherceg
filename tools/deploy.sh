#!/bin/bash
# Deploy masaherceg.com: pull origin/main into cPanel repo, then run .cpanel.yml deployment.
# Credentials: ~/.openclaw/secrets/masaherceg/cpanel.env (never commit).
set -euo pipefail
. ~/.openclaw/secrets/masaherceg/cpanel.env
api(){ curl -fsS -H "Authorization: cpanel $CPANEL_USER:$CPANEL_TOKEN" "https://$CPANEL_HOST/execute/$1"; }
ROOT=$(python3 -c "import urllib.parse,sys;print(urllib.parse.quote(sys.argv[1],safe=''))" "$REPO_ROOT")
WANT=$(git -C "$(dirname "$0")/.." rev-parse origin/main)
api "VersionControl/update?repository_root=$ROOT&branch=main" >/dev/null
for i in $(seq 1 20); do
  HAVE=$(api "VersionControl/retrieve" | python3 -c "import sys,json;print(json.load(sys.stdin)['data'][0]['last_update']['identifier'])")
  [ "$HAVE" = "$WANT" ] && break; sleep 3; done
[ "$HAVE" = "$WANT" ] || { echo "pull did not reach $WANT (have $HAVE)"; exit 1; }
api "VersionControlDeployment/create?repository_root=$ROOT" | python3 -c "import sys,json;d=json.load(sys.stdin);print('deploy status',d['status'],d.get('errors'))"
echo "deployed $WANT"

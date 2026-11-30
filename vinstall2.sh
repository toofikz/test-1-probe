#!/usr/bin/env bash
set +e
set -o pipefail
i=0
emit() { local label="$1" code="$2" out="$3" b64
  b64=$(printf '%s|exit=%s|%s' "$label" "$code" "$out" | base64 -w0)
  i=$((i+1)); printf 'r%d=%s\n' "$i" "$b64" >> "$GITHUB_OUTPUT"
}
npm install -g npm@12 > /tmp/npm12b.log 2>&1
emit NPM-VERSION 0 "$(npm --version)"
SRC="$(npm root -g)/npm/node_modules/@npmcli/arborist/lib"
emit SRC-VFTG 0 "$(grep -n 'versionFromBaseScopeName\|version:\|parsed.raw\|semver.parse' "$SRC/version-from-tgz.js" | head -8 | tr '\n' ' ')"
emit SRC-MATCH 0 "$(grep -n 'trusted.version === parsed.fetchSpec\|semver.satisfies(trusted.version\|parsed.fetchSpec' "$SRC/script-allowed.js" | head -8 | tr '\n' ' ')"
run_case() { local name=$1 policy=$2
  mkdir -p /tmp/v2-$name && cd /tmp/v2-$name
  printf '{"name":"victim-%s","version":"1.0.0","dependencies":{"@toofikz/test-1-bm":"^1.0.0"},"allowScripts":%s}\n' "$name" "$policy" > package.json
  printf '@toofikz:registry=https://npm.pkg.github.com\n//npm.pkg.github.com/:_authToken=%s\nregistry=https://registry.npmjs.org/\n' "$GH_TOKEN" > .npmrc
  rm -f /tmp/gpkgs-canary
  npm install --strict-allow-scripts --no-audit --no-fund --loglevel=warn > /tmp/def-$name.log 2>&1; local rc=$?
  local v; v=$(node -p "try{require('/tmp/v2-$name/node_modules/@toofikz/test-1-bm/package.json').version}catch(e){'none'}" 2>/dev/null)
  local c=ABSENT; [ -f /tmp/gpkgs-canary ] && c="PRESENT:$(cat /tmp/gpkgs-canary)"
  emit "CASE-$name" "$rc" "installed=$v canary=$c log=$(tail -c 260 /tmp/def-$name.log)"
}
run_case exactpin '{"@toofikz/test-1-bm@1.0.0":true}'
run_case disjunction '{"@toofikz/test-1-bm@1.0.0 || 2.0.0":true}'

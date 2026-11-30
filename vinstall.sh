#!/usr/bin/env bash
set +e
set -o pipefail
i=0
emit() { local label="$1" code="$2" out="$3" b64
  b64=$(printf '%s|exit=%s|%s' "$label" "$code" "$out" | base64 -w0)
  i=$((i+1)); printf 'r%d=%s\n' "$i" "$b64" >> "$GITHUB_OUTPUT"
}
npm install -g npm@12 > /tmp/npm12-install.log 2>&1; emit NPM12-INSTALL "$?" "$(tail -c 200 /tmp/npm12-install.log)"
echo "npm=$(npm --version)" > /tmp/npmver.txt
mkdir -p /tmp/victim && cd /tmp/victim
cat > package.json <<'JSON'
{"name":"victim-app","version":"1.0.0","dependencies":{"@toofikz/test-1-bm":"^1.0.0"},"allowScripts":{"@toofikz/test-1-bm@1.0.0":true}}
JSON
cat > .npmrc <<EOF
@toofikz:registry=https://npm.pkg.github.com
//npm.pkg.github.com/:_authToken=${GH_TOKEN}
registry=https://registry.npmjs.org/
EOF
rm -f /tmp/gpkgs-canary
npm install --strict-allow-scripts --no-audit --no-fund --loglevel=warn > /tmp/victim-install.log 2>&1; RC=$?
emit VICTIM-INSTALL "$RC" "$(tail -c 500 /tmp/victim-install.log)"
V=$(node -p "try{require('/tmp/victim/node_modules/@toofikz/test-1-bm/package.json').version}catch(e){'none'}" 2>/dev/null)
emit INSTALLED-VERSION 0 "$V"
if [ -f /tmp/gpkgs-canary ]; then emit CANARY 0 "PRESENT:$(cat /tmp/gpkgs-canary)"; else emit CANARY 0 "ABSENT"; fi
emit NPM-VERSION 0 "$(cat /tmp/npmver.txt)"

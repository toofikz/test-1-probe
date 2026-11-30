#!/usr/bin/env bash
set +e
set -o pipefail
SUF="$GITHUB_RUN_ID"
i=0
emit() { local label="$1" code="$2" out="$3" b64
  b64=$(printf '%s|exit=%s|%s' "$label" "$code" "$out" | base64 -w0)
  i=$((i+1)); printf 'r%d=%s\n' "$i" "$b64" >> "$GITHUB_OUTPUT"
}
mkpkg() { local name="$1" dir="$2"
  mkdir -p "$dir"
  printf '{"name":"%s","version":"1.0.%s","description":"test 1","publishConfig":{"registry":"https://npm.pkg.github.com"},"repository":{"type":"git","url":"https://github.com/toofikz/test-1-probe.git"}}\n' "$name" "$GITHUB_RUN_NUMBER" > "$dir/package.json"
  printf '//npm.pkg.github.com/:_authToken=%s\n' "$GH_TOKEN" > "$dir/.npmrc"
  printf '{"name":"test 1"}\n' > "$dir/index.json"
}
npmtest() { local label="$1" name="$2" dir="/tmp/npm-$i"
  mkpkg "$name" "$dir"
  local out code
  out=$(cd "$dir" && npm publish --registry https://npm.pkg.github.com 2>&1 | tail -c 900); code=$?
  emit "$label" "$code" "$out"
}
echo "TOKEN permissions test: npm publish into foreign namespaces"
npmtest NPM-tooforg "@tooforg/test-1-canary-$SUF"
npmtest NPM-toofikz2 "@toofikz2/test-1-canary-$SUF"
npmtest NPM-own "@toofikz/test-1-canary-$SUF"
docker login ghcr.io -u "$GITHUB_ACTOR" -p "$GH_TOKEN" >/dev/null 2>&1
printf 'FROM scratch\nLABEL test1=canary\n' > /tmp/Dockerfile
out=$(docker build -t "ghcr.io/tooforg/test-1-canary-$SUF:latest" /tmp 2>&1 | tail -c 600); code=$?
emit GHT-tooforg-build "$code" "$out"
out=$(docker push "ghcr.io/tooforg/test-1-canary-$SUF:latest" 2>&1 | tail -c 900); code=$?
emit GHT-tooforg-push "$code" "$out"
out=$(docker build -t "ghcr.io/toofikz/test-1-canary-$SUF:latest" /tmp 2>&1 | tail -c 300); code=$?
out=$(docker push "ghcr.io/toofikz/test-1-canary-$SUF:latest" 2>&1 | tail -c 900); code=$?
emit GHT-own-push "$code" "$out"

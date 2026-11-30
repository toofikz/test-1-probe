#!/usr/bin/env bash
set +e
set -o pipefail
SUF="$GITHUB_RUN_ID"
i=0
emit() { local label="$1" code="$2" out="$3" b64
  b64=$(printf '%s|http=%s|%s' "$label" "$code" "$out" | base64 -w0)
  i=$((i+1)); printf 'r%d=%s\n' "$i" "$b64" >> "$GITHUB_OUTPUT"
}
mkdir -p /tmp/gem/lib
cat > /tmp/gem/test-1-canary.gemspec <<EOF
Gem::Specification.new do |s|
  s.name = "test-1-canary-$SUF"
  s.version = "1.0.0"
  s.summary = "test 1"
  s.authors = ["test 1"]
  s.files = ["lib/test_1.rb"]
end
EOF
echo 'module Test1; end' > /tmp/gem/lib/test_1.rb
(cd /tmp/gem && gem build test-1-canary.gemspec >/dev/null 2>&1)
GEM="/tmp/gem/test-1-canary-$SUF-1.0.0.gem"
for owner in tooforg toofikz; do
  code=$(curl -s -o "/tmp/rb-$owner.body" -w '%{http_code}' -X POST -u "$GITHUB_ACTOR:$GH_TOKEN" -H 'Content-Type: application/octet-stream' --data-binary @"$GEM" "https://rubygems.pkg.github.com/$owner/api/v1/gems")
  emit "RUBY-$owner" "$code" "$(head -c 260 "/tmp/rb-$owner.body")"
done
mkdir -p /tmp/nu
cat > /tmp/nu/test.nuspec <<EOF
<?xml version="1.0"?><package xmlns="http://schemas.microsoft.com/packaging/2013/05/nuspec.xsd"><metadata><id>test-1-canary-$SUF</id><version>1.0.0</version><authors>test 1</authors><description>test 1</description></metadata></package>
EOF
(cd /tmp/nu && zip -q test.nupkg test.nuspec)
for owner in tooforg toofikz; do
  code=$(curl -s -o "/tmp/nu-$owner.body" -w '%{http_code}' -X PUT -u "$GITHUB_ACTOR:$GH_TOKEN" -H 'Content-Type: application/octet-stream' --data-binary @/tmp/nu/test.nupkg "https://nuget.pkg.github.com/$owner/api/v2/package")
  emit "NUGET-$owner" "$code" "$(head -c 260 "/tmp/nu-$owner.body")"
done

#!/usr/bin/env bash
set +e
set -o pipefail
SUF="$GITHUB_RUN_ID"
G="test1canary$SUF"
i=0
emit() { local label="$1" code="$2" out="$3" b64
  b64=$(printf '%s|http=%s|%s' "$label" "$code" "$out" | base64 -w0)
  i=$((i+1)); printf 'r%d=%s\n' "$i" "$b64" >> "$GITHUB_OUTPUT"
}
POM=$(mktemp); JAR=$(mktemp)
cat > "$POM" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"><modelVersion>4.0.0</modelVersion><groupId>com.test1</groupId><artifactId>$G</artifactId><version>1.0.0</version><packaging>jar</packaging><description>test 1</description></project>
EOF
printf 'test 1 canary\n' > "$JAR"
for path in "tooforg/public-test-repo" "toofikz2/if-actor-probe" "toofikz/test-1-probe"; do
  base="https://maven.pkg.github.com/$path/com/test1/$G/1.0.0/$G-1.0.0"
  code=$(curl -s -o /tmp/mvn-pom.body -w '%{http_code}' -X PUT -u "$GITHUB_ACTOR:$GH_TOKEN" -H 'Content-Type: application/xml' --data-binary @"$POM" "$base.pom")
  emit "MAVEN-pom-$path" "$code" "$(head -c 200 /tmp/mvn-pom.body)"
  code=$(curl -s -o /tmp/mvn-jar.body -w '%{http_code}' -X PUT -u "$GITHUB_ACTOR:$GH_TOKEN" -H 'Content-Type: application/java-archive' --data-binary @"$JAR" "$base.jar")
  emit "MAVEN-jar-$path" "$code" "$(head -c 200 /tmp/mvn-jar.body)"
done

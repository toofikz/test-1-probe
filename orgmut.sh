#!/usr/bin/env bash
set +e
set -o pipefail
API=https://api.github.com
i=0
run() { local label="$1" q="$2" resp b64
  resp=$(curl -s -m 20 -H "Authorization: bearer $GH_TOKEN" -H 'Content-Type: application/json' -X POST "$API/graphql" -d "$(python3 -c 'import json,sys;print(json.dumps({"query":sys.argv[1]}))' "$q")")
  b64=$(printf '%s|%s' "$label" "$resp" | base64 -w0)
  i=$((i+1)); printf 'r%d=%s\n' "$i" "$b64" >> "$GITHUB_OUTPUT"
}
run STATUS-set 'mutation{setIssueStatus(input:{issueId:"I_kwDORspX2c8AAAABjxG8kQ",statusId:"IS_kgAC"}){clientMutationId}}'
run RELATE-add 'mutation{addRelatesTo(input:{issueId:"I_kwDORspX2c8AAAABjxG8kQ",relatedIssueId:"I_kwDORspX2c8AAAABLRgHCQ"}){clientMutationId}}'

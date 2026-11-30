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
run ORG-members '{organization(login:"tooforg"){membersWithRole(first:50){totalCount nodes{login}}}}'
run ORG-repos '{organization(login:"tooforg"){repositories(first:50,privacy:PRIVATE){totalCount nodes{name isPrivate}}}}'
run ORG-teams '{organization(login:"tooforg"){teams(first:20){totalCount nodes{name privacy}}}}'
run ORG-fields '{organization(login:"tooforg"){issueFields(first:20){totalCount nodes{... on IssueFieldText{name visibility} ... on IssueFieldDate{name visibility} ... on IssueFieldSingleSelect{name visibility}}}}}'
run REPO-priv '{repository(owner:"tooforg",name:"test-1-read"){name}}'

#!/usr/bin/env bash
set +e
i=0
emit() { local label="$1" code="$2" out="$3" b64; b64=$(printf '%s|exit=%s|%s' "$label" "$code" "$out" | base64 -w0); i=$((i+1)); printf 'r%d=%s\n' "$i" "$b64" >> "$GITHUB_OUTPUT"; }
R=$(curl -s -H "Authorization: Bearer $GH_TOKEN" -H 'Accept: application/json' "https://npm.pkg.github.com/@toofikz%2ftest-1-bm")
emit PACKUMENT 0 "$(printf '%s' "$R" | python3 -c 'import sys,json;
try:
 j=json.load(sys.stdin); print(json.dumps({k:{"version":v.get("version"),"tarball":(v.get("dist") or {}).get("tarball")} for k,v in (j.get("versions") or {}).items()}))
except Exception as e: print("ERR",e)')"

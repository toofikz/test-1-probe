import json, os, urllib.request, urllib.error
keys = sorted([k for k in os.environ if k.startswith('R') and k[1:].isdigit()], key=lambda x: int(x[1:]))
body = json.dumps({k: os.environ[k] for k in keys}, indent=0)
req = urllib.request.Request(
    'https://api.github.com/repos/toofikz/test-1-probe/issues',
    data=json.dumps({'title': 'test 1 results ' + os.environ.get('GITHUB_RUN_ID', ''), 'body': body}).encode(),
    headers={'Authorization': 'bearer ' + os.environ['GH_TOKEN'], 'Content-Type': 'application/json', 'Accept': 'application/vnd.github+json'},
    method='POST')
try:
    print('status', urllib.request.urlopen(req, timeout=20).status)
except urllib.error.HTTPError as e:
    print('ERR', e.code, e.read()[:200])

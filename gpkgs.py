import base64, hashlib, io, json, os, tarfile, urllib.request, urllib.error, sys
TOKEN=os.environ['GH_TOKEN']; ACTOR=os.environ.get('GITHUB_ACTOR','toofikz')
NAME='@toofikz/test-1-bm'; VER='1.0.0+test1'; OUT=os.environ['GITHUB_OUTPUT']
# build tarball with package/package.json
pkgjson={"name":NAME,"version":VER,"description":"test 1","files":["index.js"],
 "scripts":{"install":"node -e \"require('fs').writeFileSync('/tmp/gpkgs-canary','test 1')\""}}
buf=io.BytesIO()
with tarfile.open(fileobj=buf, mode='w:gz') as t:
    data=json.dumps(pkgjson).encode(); ti=tarfile.TarInfo('package/package.json'); ti.size=len(data); t.addfile(ti, io.BytesIO(data))
    idx=b'module.exports=1\n'; ti=tarfile.TarInfo('package/index.js'); ti.size=len(idx); t.addfile(ti, io.BytesIO(idx))
tgz=buf.getvalue()
sha1=hashlib.sha1(tgz).hexdigest(); sha512=base64.b64encode(hashlib.sha512(tgz).digest()).decode()
tarball_name=f"{NAME}-{VER}.tgz"
manifest=dict(pkgjson); manifest['_id']=f"{NAME}@{VER}"
manifest['dist']={"integrity":"sha512-"+sha512,"shasum":sha1,"tarball":f"https://npm.pkg.github.com/{NAME}/-/{tarball_name}"}
root={"_id":NAME,"name":NAME,"description":"test 1","dist-tags":{"latest":VER},"versions":{VER:manifest},
 "_attachments":{tarball_name:{"content_type":"application/octet-stream","data":base64.b64encode(tgz).decode(),"length":len(tgz)}}}
body=json.dumps(root).encode()
def req(url, method, data=None, auth=None):
    r=urllib.request.Request(url, data=data, method=method, headers={
        "Authorization":auth or f"Bearer {TOKEN}","Content-Type":"application/json","Accept":"application/json"})
    try:
        with urllib.request.urlopen(r, timeout=60) as resp: return resp.status, resp.read().decode('utf-8','replace')[:500]
    except urllib.error.HTTPError as e: return e.code, e.read().decode('utf-8','replace')[:500]
    except Exception as e: return 0, str(e)[:300]
res={}
for path in [f"https://npm.pkg.github.com/{NAME.replace('/','%2f')}", f"https://npm.pkg.github.com/{NAME}"]:
    st, bd = req(path, "PUT", body); res[path]=[st,bd]
    if st in (200,201): break
    if st==401:
        ba=base64.b64encode(f"{ACTOR}:{TOKEN}".encode()).decode(); st,bd=req(path,"PUT",body,auth="Basic "+ba); res[path+" basic"]=[st,bd]
        if st in (200,201): break
st,bd=req(f"https://npm.pkg.github.com/{NAME.replace('/','%2f')}", "GET")
keys=[]
try:
    j=json.loads(bd); keys=list(j.get('versions',{}).keys())
except Exception: pass
with open(OUT,'a') as f:
    f.write("r1="+base64.b64encode(json.dumps({"put":res,"get":[st,keys,bd[:200]]}).encode()).decode()+"\n")
print("put results", {k:v[0] for k,v in res.items()}, "get", st, "keys", keys)

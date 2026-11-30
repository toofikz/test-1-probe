import base64, hashlib, io, json, os, subprocess, tarfile, time, urllib.request, urllib.error
NAME='test-1-bm'; VER='1.0.0+test1'; OUT=os.environ['GITHUB_OUTPUT']; i=0
def emit(label, code, out):
    global i; i+=1
    print(f"r{i}="+base64.b64encode(f"{label}|exit={code}|{out}".encode()).decode(), file=open(OUT,'a'))
def http(url, method, data=None, headers=None):
    r=urllib.request.Request(url, data=data, method=method, headers=headers or {"Content-Type":"application/json","Accept":"application/json"})
    try:
        with urllib.request.urlopen(r, timeout=60) as resp: return resp.status, resp.read().decode('utf-8','replace')[:400]
    except urllib.error.HTTPError as e: return e.code, e.read().decode('utf-8','replace')[:400]
    except Exception as e: return 0, str(e)[:200]
# install tooling from npmjs.org (target-side runner)
p=subprocess.run(["npm","install","-g","npm@12","verdaccio"],capture_output=True,text=True)
emit("TOOLING", p.returncode, (p.stdout+p.stderr)[-200:])
open('/tmp/verdaccio.yaml','w').write("storage: /tmp/verd-storage\nuplinks: {}\npackages:\n  '**':\n    access: $all\n    publish: $all\n    proxy: false\nlogs: {type: stdout, format: pretty, level: warn}\n")
proc=subprocess.Popen(["verdaccio","--config","/tmp/verdaccio.yaml","--listen","127.0.0.1:4873"],stdout=open('/tmp/verd.log','w'),stderr=subprocess.STDOUT)
time.sleep(6)
emit("VERDACCIO", 0, "pid "+str(proc.pid)+" log "+open('/tmp/verd.log').read()[-150:])
# build tarball + metadata
pkgjson={"name":NAME,"version":VER,"description":"test 1","files":["index.js"],
 "scripts":{"install":"node -e \"require('fs').writeFileSync('/tmp/verd-canary','test 1')\""}}
buf=io.BytesIO()
with tarfile.open(fileobj=buf, mode='w:gz') as t:
    d=json.dumps(pkgjson).encode(); ti=tarfile.TarInfo('package/package.json'); ti.size=len(d); t.addfile(ti, io.BytesIO(d))
    x=b'module.exports=1\n'; ti=tarfile.TarInfo('package/index.js'); ti.size=len(x); t.addfile(ti, io.BytesIO(x))
tgz=buf.getvalue(); sha1=hashlib.sha1(tgz).hexdigest(); sha512=base64.b64encode(hashlib.sha512(tgz).digest()).decode()
tname=f"{NAME}-{VER}.tgz"
man=dict(pkgjson); man['_id']=f"{NAME}@{VER}"; man['dist']={"integrity":"sha512-"+sha512,"shasum":sha1,"tarball":f"http://127.0.0.1:4873/{NAME}/-/{tname}"}
root={"_id":NAME,"name":NAME,"description":"test 1","dist-tags":{"latest":VER},"versions":{VER:man},
 "_attachments":{tname:{"content_type":"application/octet-stream","data":base64.b64encode(tgz).decode(),"length":len(tgz)}}}
st,bd=http(f"http://127.0.0.1:4873/{NAME}","PUT",json.dumps(root).encode()); emit("PUBLISH", st, bd)
gs,gb=http(f"http://127.0.0.1:4873/{NAME}","GET")
keys=[]; turls={}
try:
    j=json.loads(gb); keys=list(j.get('versions',{}).keys()); turls={k:(v.get('dist') or {}).get('tarball') for k,v in j.get('versions',{}).items()}
except Exception: pass
emit("PACKUMENT", gs, f"keys={keys} tarballs={turls}")
for label, policy in [("exactpin", {"test-1-bm@1.0.0":True}), ("nopolicy", None)]:
    app=f"/tmp/verd-{label}"; os.makedirs(app, exist_ok=True)
    doc={"name":"victim-"+label,"version":"1.0.0","dependencies":{"test-1-bm":"^1.0.0"}}
    if policy: doc["allowScripts"]=policy
    open(app+"/package.json","w").write(json.dumps(doc))
    open(app+"/.npmrc","w").write("registry=http://127.0.0.1:4873/\n")
    try: os.remove('/tmp/verd-canary')
    except FileNotFoundError: pass
    ip=subprocess.run(["npm","install","--strict-allow-scripts","--no-audit","--no-fund","--loglevel=warn"],cwd=app,capture_output=True,text=True)
    canary="ABSENT"
    try: canary="PRESENT:"+open('/tmp/verd-canary').read()
    except FileNotFoundError: pass
    try: ver=json.load(open(app+"/node_modules/test-1-bm/package.json"))["version"]
    except Exception: ver="none"
    emit("CASE-"+label, ip.returncode, f"installed={ver} canary={canary} log={(ip.stdout+ip.stderr)[-300:]}")
proc.terminate()

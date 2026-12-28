import json, random, sys, glob, subprocess, os
seed=int(sys.argv[1]); outf=sys.argv[2]; per=int(sys.argv[3]); root=sys.argv[4]
random.seed(seed)
files=[f for f in glob.glob(root+"/**/*.js",recursive=True) if 1500<os.path.getsize(f)<6000]
files.sort(); random.shuffle(files)
out=[]
for f in files:
    if len(out)>=per: break
    src=open(f,encoding="utf-8",errors="replace").read()
    if "\t" in src or "`" in src and src.count("`")%2: continue
    tok=subprocess.run(["node","js_tokens.js",f],capture_output=True,text=True).stdout
    if tok.startswith("ERROR") or not tok: continue
    L=src.split("\n")
    ks=random.sample(["flatten","tabs","trailing","halfindent"],random.randint(1,2))
    for k in ks:
        if k=="flatten": L=[l.lstrip(" ") for l in L]
        elif k=="tabs": L=[l.replace("    ","\t",1) if l.startswith("    ") and random.random()<0.5 else l for l in L]
        elif k=="trailing": L=[l+"  " if l.strip() and random.random()<0.3 else l for l in L]
        elif k=="halfindent": L=[(" "*((len(l)-len(l.lstrip(" ")))//2))+l.lstrip(" ") for l in L]
    s="\n".join(L)
    out.append({"id":"J%03d"%len(out),"in":"```js\n"+s+"\n```","orig_file":f,"kinds":ks})
open(outf,"w").write("".join(json.dumps(x)+"\n" for x in out))
print(len(out))

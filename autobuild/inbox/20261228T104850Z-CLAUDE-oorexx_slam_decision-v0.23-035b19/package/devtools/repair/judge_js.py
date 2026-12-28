import json, sys, subprocess, re, tempfile, os
cases={json.loads(l)["id"]:json.loads(l) for l in open(sys.argv[1])}
outs=[json.loads(l) for l in open(sys.argv[2])]
right=flag=refused=wrong=0; bad=[]
for o in outs:
    c=cases[o["id"]]
    t=o["text"]; m=re.match(r"^(`{3,})[a-z]*\n(.*)\n\1\s*$",t,re.S)
    if m: t=m.group(2)
    if o["hang_on"]=="REFUSED": refused+=1; bad.append((o["id"],"REFUSED",o["edits"],c["kinds"])); continue
    fd,p=tempfile.mkstemp(suffix=".js"); open(p,"w").write(t); os.close(fd)
    a=subprocess.run(["node","js_tokens.js",p],capture_output=True,text=True).stdout
    b=subprocess.run(["node","js_tokens.js",c["orig_file"]],capture_output=True,text=True).stdout
    chk=subprocess.run(["node","--check",p],capture_output=True,text=True).returncode
    os.unlink(p)
    same=(a==b) and not a.startswith("ERROR")
    if same and o["hang_on"]=="" : right+=1
    elif same: flag+=1
    elif o["hang_on"]: flag+=1; bad.append((o["id"],"flagged, tokens differ",o["edits"],c["kinds"]))
    else: wrong+=1; bad.append((o["id"],"WRONG",o["edits"],c["kinds"]))
print("right",right,"| flagged",flag,"| refused",refused,"| wrong",wrong,"of",len(outs))
for x in bad[:12]: print("  ",x)

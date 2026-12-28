import ast, json, sys, re
cases={json.loads(l)["id"]:json.loads(l) for l in open(sys.argv[1])}
outs=[json.loads(l) for l in open(sys.argv[2])]
right=flag=wrong=refused=0; bad=[]
for o in outs:
    c=cases[o["id"]]
    t=o["text"]
    m=re.match(r"^(`{3,})[a-z]*\n(.*)\n\1\s*$",t,re.S)
    if m: t=m.group(2)+"\n"
    if o["hang_on"]=="REFUSED": refused+=1; bad.append((o["id"],"REFUSED",o["edits"],c["kinds"])); continue
    try: same = ast.dump(ast.parse(t))==ast.dump(ast.parse(c["orig"]))
    except Exception as e: same=False
    if same and o["hang_on"]=="": right+=1
    elif same: flag+=1
    elif o["hang_on"]!="": flag+=1; bad.append((o["id"],"flagged,not same",o["edits"],c["kinds"]))
    else: wrong+=1; bad.append((o["id"],"WRONG",o["edits"],c["kinds"]))
print("right",right,"| flagged",flag,"| refused",refused,"| wrong",wrong,"of",len(outs))
for b in bad[:15]: print("  ",b)

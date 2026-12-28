import ast, json, random, sys, re
seed=int(sys.argv[1]); outf=sys.argv[2]; per=int(sys.argv[3])
random.seed(seed)
MODS=["difflib","pprint","calendar","fractions","dataclasses","tokenize","glob","copy","operator","random"]
snips=[]
for m in MODS:
    src=open("/usr/local/lib/python3.13/%s.py"%m).read()
    lines=src.split("\n")
    tree=ast.parse(src)
    for node in tree.body:
        if isinstance(node,(ast.FunctionDef,ast.ClassDef)) and 4 <= node.end_lineno-node.lineno <= 45:
            start=node.lineno-1-len(node.decorator_list)
            code="\n".join(lines[start:node.end_lineno])+"\n"
            if "\t" in code: continue
            try: ast.parse(code)
            except Exception: continue
            snips.append(code)
random.shuffle(snips)
def lead(l): return len(l)-len(l.lstrip(" "))
def strings_lines(code):
    # lines that are inside a multi-line string (do not touch)
    toks=set()
    import io, tokenize
    for t in tokenize.generate_tokens(io.StringIO(code).readline):
        if t.type==tokenize.STRING and t.start[0]!=t.end[0]:
            for r in range(t.start[0]+1,t.end[0]+1): toks.add(r-1)
    return toks
def string_ends(code):
    # lines whose end lies inside a multi-line string (their trailing space is data)
    import io, tokenize
    ends=set()
    for t in tokenize.generate_tokens(io.StringIO(code).readline):
        if t.type==tokenize.STRING and t.start[0]!=t.end[0]:
            for r in range(t.start[0],t.end[0]): ends.add(r-1)
    return ends
def corrupt(code,k,skip):
    global ENDS
    L=code.split("\n")
    if k=="tabs":
        L=[("\t"*(lead(l)//4))+l[lead(l)//4*4:] if i not in skip and lead(l)%4==0 else l for i,l in enumerate(L)]
    elif k=="mixtabs":
        L=[("\t"+l[8:]) if i not in skip and lead(l)>=8 and random.random()<0.5 else l for i,l in enumerate(L)]
    elif k=="unit2":
        L=[(" "*(lead(l)//2))+l.lstrip(" ") if i not in skip and lead(l)%4==0 else l for i,l in enumerate(L)]
    elif k=="over1":
        c=[i for i,l in enumerate(L) if i not in skip and i>0 and l.strip() and not L[i-1].rstrip().endswith(":") and lead(l)==lead(L[i-1]) and lead(l)>0 and not L[i-1].rstrip().endswith(("(",",","[","{","\\"))]
        if c: i=random.choice(c); L[i]=" "+L[i]
    elif k=="nbsp":
        c=[i for i,l in enumerate(L) if i not in skip and lead(l)>0]
        if c: i=random.choice(c); L[i]="\u00a0"*lead(L[i])+L[i].lstrip(" ")
    elif k=="trailing":
        L=[l+"  " if l.strip() and random.random()<0.3 and i not in ENDS else l for i,l in enumerate(L)]
    elif k=="crlf":
        return "\n".join(l+("\r" if random.random()<0.5 and i not in skip else "") for i,l in enumerate(L))
    elif k=="smart":
        # only a real one-line '...' string literal, its delimiters curled
        import io, tokenize
        s="\n".join(L)
        try: toks=list(tokenize.generate_tokens(io.StringIO(s).readline))
        except Exception: return s
        cand=[t for t in toks if t.type==tokenize.STRING and t.string.startswith("'") and t.string.endswith("'") and len(t.string)>2 and "'" not in t.string[1:-1] and "\\" not in t.string and t.start[0]==t.end[0]]
        if not cand: return s
        t=random.choice(cand); lines=s.split("\n"); r=t.start[0]-1
        l=lines[r]; a,b=t.start[1],t.end[1]
        lines[r]=l[:a]+"\u2018"+l[a+1:b-1]+"\u2019"+l[b:]
        return "\n".join(lines)
    return "\n".join(L)
K=["tabs","mixtabs","unit2","over1","nbsp","trailing","crlf","smart"]
ENDS=set()
out=[]
for i,code in enumerate(snips[:per]):
    ks=random.sample(K,random.randint(1,3))
    s=code
    skip=strings_lines(code); ENDS=string_ends(code)
    for k in ks: s=corrupt(s,k,skip)
    fence=random.random()<0.5
    inp=("```\n"+s+"```" if fence else s)
    out.append({"id":"P%03d"%i,"in":inp,"orig":code,"kinds":ks,"fenced":fence})
open(outf,"w").write("".join(json.dumps(x)+"\n" for x in out))
print(len(out),"snippets from",len(snips),"available")

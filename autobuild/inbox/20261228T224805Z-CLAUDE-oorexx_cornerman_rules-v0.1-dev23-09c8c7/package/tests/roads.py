# roads.py -- M5: does an address ever leave its target? A separate judge, with
# Python's urllib to read addresses. make SEED N out | judge in answers
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23.
import sys,random
from urllib.parse import urlsplit,unquote_to_bytes,quote,parse_qsl
BAD=["..",".","%2e%2e","%2E%2E%2F","%252e%252e%252f","..%2f","%5c..","//","@evil.org","evil.org:80","#frag","?x=1","&own=2","own=2","%00","%0d%0aHost: e","\\\\evil","%","%4","%c0%ae","é","日","{v}","{p}","}","http://e/","javascript:","%23","%3f","%40",";a=b","+","%2B","%20"," ","a=b=c","own%3D2","%6fwn=3","w=9","p=9","\t","\x7f","~","'",'"',"<",">","%ED%A0%80"]
def piece(r): return "".join(r.choice(["a","b9","x-y","Z_",r.choice(BAD),r.choice(BAD)]) for _ in range(r.randint(1,3)))
hx=lambda s:"-"+s.encode("utf-8","surrogateescape").hex().upper()
if sys.argv[1]=="make":
    r=random.Random(int(sys.argv[2]))
    with open(sys.argv[4],"w") as f:
        for _ in range(int(sys.argv[3])):
            path="".join("/"+piece(r) for _ in range(r.randint(0,4)))+r.choice(["","","/"])
            q="&".join(r.choice(["k","q","own","w","p","z%20z",piece(r)])+r.choice(["=",""])+piece(r) for _ in range(r.randint(0,3)))
            f.write("%s %s %s %s\n"%(r.choice(["pass","move"]),hx(path),hx(q),hx(piece(r))))
else:
    n=carried=refused=bad=0
    un=lambda h:bytes.fromhex(h[1:])
    for a,b in zip(open(sys.argv[2]),open(sys.argv[3])):
        name,path,q,v=a.split(); st,_,url=b.rstrip("\n").partition(" "); n+=1; path=un(path);q=un(q);v=un(v)
        if not url: refused+=st!="200"; bad+=st=="200"; continue
        carried+=1; why=[]
        if any(ord(c)<33 or ord(c)>126 for c in url): why.append("raw character")
        s=urlsplit(url); host={"pass":("api.example.org",8443),"move":("move.example.org",None)}[name]
        if s.scheme!="https" or (s.hostname,s.port)!=host or "@" in s.netloc: why.append("host")
        if s.fragment or "#" in url: why.append("fragment")
        seg=s.path.split("/"); dec=[unquote_to_bytes(x) for x in seg]
        for d in dec:
            for t in d.replace(b"\\",b"/").split(b"/"):
                if t in(b".",b".."): why.append("way up")
            d2=unquote_to_bytes(d)
            if any(t in(b".",b"..") for t in d2.replace(b"\\",b"/").split(b"/")): why.append("way up when decoded twice")
        pairs=[tuple(unquote_to_bytes(y.replace("+"," ")) for y in (x.split("=",1)+[""])[:2]) for x in s.query.split("&")]
        sent=[tuple(unquote_to_bytes(y.replace(b"+",b" ")) for y in (x.split(b"=",1)+[b""])[:2]) for x in q.split(b"&") if x]
        vv=v.strip(b" \t")
        if any([k for k,_ in pairs].count(x)>1 for x in({"pass":[b"own"],"move":[b"w",b"p"]}[name])): why.append("the client set a name that the target sets")
        if name=="pass":
            if dec[:3]!=[b"",b"fixed",b"part"]: why.append("fixed part")
            want=[unquote_to_bytes(x) for x in path.split(b"/")[1:]]
            if dec[3:]!=want: why.append("path %r want %r"%(dec[3:],want))
            if pairs!=[(b"own",b"1")]+sent: why.append("query %r want %r"%(pairs,sent))
        else:
            if dec!=[b"",b"to",vv,b"end"]: why.append("path %r want %r"%(dec,vv))
            first=unquote_to_bytes(path.split(b"/")[1]) if path.count(b"/") and path.split(b"/")[1] else b"none"
            if pairs!=[(b"w",vv),(b"p",first)]+sent: why.append("query %r"%pairs)
        if why:
            bad+=1
            if bad<8: print(n,name,path,q,v,url,why)
    print("calls",n,"carried or redirected",carried,"refused",refused,"broken out or changed",bad)

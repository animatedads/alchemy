"""Source-only stdio witnesses. Python is the test client, not a product dependency."""
import json, os, selectors, subprocess, sys

checks = 0
def check(x, msg):
    global checks
    if not x:
        raise AssertionError(msg)
    checks += 1
    print("PASS", msg)

class Client:
    def __init__(self, mcp=False):
        self.mcp = mcp
        self.p = subprocess.Popen(["rexx", "bench_api.rex"] + (["mcp"] if mcp else []),
                                  stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                  stderr=subprocess.PIPE, bufsize=0)
        self.sel = selectors.DefaultSelector()
        self.sel.register(self.p.stdout, selectors.EVENT_READ)
        self.buf = b""
        self.n = 0
    def send(self, req):
        self.p.stdin.write(json.dumps(req, separators=(",",":")).encode()+b"\n")
        self.p.stdin.flush()
    def read(self):
        while b"\n" not in self.buf:
            if not self.sel.select(20):
                raise AssertionError("stdio response timeout")
            chunk = os.read(self.p.stdout.fileno(),65536)
            if not chunk:
                raise AssertionError("stdio ended: "+self.p.stderr.read().decode(errors="replace"))
            self.buf += chunk
        line, self.buf = self.buf.split(b"\n",1)
        return json.loads(line)
    def req(self, op, **args):
        self.n += 1
        if self.mcp:
            self.send({"jsonrpc":"2.0","id":self.n,"method":"tools/call",
                       "params":{"name":"bench_c_"+op,"arguments":args}})
            r = self.read()
            assert r["jsonrpc"]=="2.0" and r["id"]==self.n, r
            result = r["result"]
            return not result["isError"],json.loads(result["content"][0]["text"])
        self.send({"id":self.n,"op":op,**args})
        r=self.read()
        assert r["id"]==self.n, r
        return r["ok"],r.get("data",r.get("error"))
    def call(self,op,**args):
        ok,data=self.req(op,**args)
        assert ok,(op,data)
        return data
    def close(self):
        self.p.stdin.close()
        self.p.wait(timeout=10)
        assert self.p.returncode==0,self.p.stderr.read()
        assert not self.buf
        self.sel.close()

src = """#include <api.h>
int main() {
 int x=1;
 if(fetch(&x)!=0) {
    if(recover(&x)!=0) return -9;
 }
 return x;
}"""
for mcp in (False, True):
    c=Client(mcp)
    prefix="MCP " if mcp else "JSON "
    try:
        if mcp:
            c.send({"jsonrpc":"2.0","id":"007","method":"initialize","params":{"protocolVersion":"2024-11-05"}})
            r=c.read()
            check(r["jsonrpc"]=="2.0" and r["id"]=="007" and r["result"]["protocolVersion"]=="2024-11-05","MCP initialize and exact string request id")
            c.send({"jsonrpc":"2.0","method":"notifications/initialized"})
            c.send({"jsonrpc":"2.0","id":2,"method":"tools/list"})
            r=c.read()
            ts=r["result"]["tools"]
            check(r["id"]==2 and len(ts)==13 and all("inputSchema" in t for t in ts),"MCP 13 advertised tools, notification has no response")
        endian_src="int main(){unsigned int x=0x12345678U;unsigned char *p=(unsigned char*)&x;return p[0];}"
        st=c.call("open",source=endian_src,dialect="aix-openxl",dialectOptions={"CPU":"pwr10"})
        check(st["abi"]=="aix-power64-integer" and st["byteOrder"]=="big" and st["dialectOptions"]["CPU"]=="pwr10",prefix+"AIX selectable profile")
        check(c.call("finish")["result"]=="18",prefix+" AIX big endian")
        check(c.call("rewind",step=1)["abi"]=="aix-power64-integer" and c.call("finish")["result"]=="18",prefix+" AIX replay retains profile")
        ok,_=c.req("open",source=endian_src,dialect="aix-openxl",dialectOptions={"MODE":"16"})
        check(not ok and c.call("state")["abi"]=="aix-power64-integer",prefix+" unsupported ABI refused without replacing session")
        ok,_=c.req("open",source=endian_src,dialect="untrusted")
        check(not ok,prefix+" arbitrary profile refused")
        check(c.call("open",source=endian_src)["byteOrder"]=="little" and c.call("finish")["result"]=="120",prefix+" ISO profile resets endian")
        chars="int main(){char c=255;return c;}"
        for mode in ("32","64"):
            st=c.call("open",source=chars,dialect="aix-openxl",dialectOptions={"MODE":mode})
            check(st["plainCharSigned"]=="0" and st["dialectOptions"]["CHAR"]=="unsigned" and c.call("finish")["result"]=="255",prefix+" AIX default unsigned "+mode)
            check(c.call("rewind",step=1)["plainCharSigned"]=="0" and c.call("finish")["result"]=="255",prefix+" AIX default unsigned replay "+mode)

        st=c.call("open",source=chars,dialect="aix-openxl",dialectOptions={"CHAR":"unsigned"})
        check(st["plainCharSigned"]=="0" and c.call("finish")["result"]=="255",prefix+" AIX unsigned char via API")
        st=c.call("open",source=chars,dialect="aix-openxl",dialectOptions={"CHAR":"signed"})
        check(st["plainCharSigned"]=="1" and c.call("finish")["result"]=="-1",prefix+" AIX signed char via API")
        st=c.call("open",source='int main(){int x;scanf("%d",&x);return x;}',input="42")
        check(c.call("finish")["result"]=="42",prefix+" formatted input via API")
        evs=c.call("inspect",field="audit",count=500)["rows"]
        writer=next(e for e in evs if e[2]=="WRITE" and "builtin:scanf" in e[4])
        reader=next(e for e in evs if e[2]=="READ" and e[8]==writer[0])
        check(c.call("why",event=int(reader[0]))["rows"][1][0]==writer[0],prefix+" scanf writer visible over API")
        model_src="int main(){return sizeof(long)*10+sizeof(void*);}"
        st=c.call("open",source=model_src,dialect="aix-openxl",dialectOptions={"MODE":"32"})
        check(st["abi"]=="aix-power32-integer" and st["pointerBytes"]=="4" and st["longBytes"]=="4",prefix+" AIX ILP32 profile")
        check(c.call("finish")["result"]=="44" and c.call("rewind",step=1)["pointerBytes"]=="4" and c.call("finish")["result"]=="44",prefix+" ILP32 replay")
        st=c.call("open",source=model_src,dialect="aix-openxl",dialectOptions={"MODE":"64"})
        check(st["pointerBytes"]=="8" and c.call("finish")["result"]=="88",prefix+" LP64 after ILP32")
        opened=c.call("open",source=src,headers=[["api.h","int fetch(int *out); int recover(int *out);"]],
                      dummies=[["fetch",1,[[0,[[1,10]]]]],["recover",1,[[0,[[1,42]]]]]])
        check(opened["status"]=="READY",prefix+"session open")
        check(c.call("finish")["result"]=="10",prefix+"source execution")
        exp=c.call("explore",catalog=[["fetch","bad",-5,[]],["recover","bad",-7,[]]],
                   depth=2,includeAlloc=0)
        check(exp["baseline"]["result"]=="10" and [x["result"] for x in exp["scenarios"]]==["42","-9"],
              prefix+"dynamic branching and nested recovery")
        check(exp["scenarios"][1]["parent"]=="1" and exp["scenarios"][1]["allReached"]=="1",prefix+"timeline lineage")
        page=c.call("inspect",field="faultHits",timeline=2,first=2,count=1)
        check(page["total"]=="2" and page["rows"][0][1]=="recover",prefix+"paged alternative fault history")
        why=c.call("why",timeline=2,event=int(page["rows"][0][7]))
        check(why["rows"][0][2]=="INJECT",prefix+"fault audit provenance")
        st=c.call("select",timeline=2,step=int(page["rows"][0][3]))
        check(st["status"]=="PAUSE" and st["faultHits"]=="1",prefix+"select and rewind branch")
        check(c.call("step")["faultHits"]=="2",prefix+"commit fault by stepping")
        check(c.call("finish")["result"]=="-9",prefix+"replayed branch result")
        check(c.call("select",timeline=0)["status"]=="PAUSE" and c.call("finish")["result"]=="10",prefix+"baseline preserved")
        p=c.call("inspect",field="variableTrace",timeline=0,first=1,count=500)
        ret=next(x for x in p["rows"] if x[2]=="stmt:return")
        st=c.call("rewind",step=int(ret[0]))
        x=next(x for x in st["variables"] if x[1]=="x")
        proof=c.call("why",event=int(x[6]))
        check("dummy:fetch#1" in proof["rows"][0][4],prefix+"last writer identifies dummy API")
        edit=c.call("edit",label=x[0],value=99)
        check(edit["status"]=="PAUSE" and c.call("finish")["result"]=="99",prefix+"manual intervention over transport")
        check(c.call("removeEdit",editId=int(edit["editId"]))["status"]=="PAUSE" and c.call("finish")["result"]=="10",prefix+"undo intervention")
        check(not c.req("why",event=99999)[0] and c.call("state")["result"]=="10",prefix+"bad request is recoverable")
        c.call("open",sourceHex=b"int main(){return 2147483647;}".hex())
        check(c.call("finish")["result"]=="2147483647",prefix+"byte-exact source and integer text")
    finally:
        c.close()
print(f"API {checks} assertions, 0 failures")

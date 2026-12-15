"""GDB-side probe for the exact existing diagnostic guest.
Loaded only by GDB, after connection to the private local QEMU socket.
Architecture Tom Dyer; implementation ChatGPT. No changes to native ELF.
"""
import gdb
import json
import os

sites=json.loads(os.environ["UMI_GDB_SITES"])
ram=int(os.environ["UMI_GDB_RAM_BYTES"])
pending={}
counts={}
def reg(n):
    return int(gdb.parse_and_eval("$"+n)) & ((1<<64)-1)
def log(*parts):
    gdb.write("UMI_DIAG "+" ".join(str(x) for x in parts)+"\n")
    gdb.flush()
def text_at(addr):
    if not 0x400000<=addr<ram: return "<outside diagnostic guest range>"
    data=bytearray()
    try:
        for i in range(min(256,ram-addr)):
            b=bytes(gdb.selected_inferior().read_memory(addr+i,1))
            if b==b"\0": break
            data+=b
    except gdb.MemoryError:
        return "<unreadable>"
    return repr(bytes(data))
class AllocEntry(gdb.Breakpoint):
    def __init__(self,name,addr,arg):
        super().__init__("*"+hex(addr),internal=True)
        self.name=name; self.arg=arg
    def stop(self):
        sp=reg("rsp")
        n=reg(self.arg)
        pending[(self.name,sp)]=n
        c=counts.setdefault(self.name,{"entries":0,"returns":0,"null":0,"largest":0})
        c["entries"]+=1; c["largest"]=max(c["largest"],n)
        return False
class AllocReturn(gdb.Breakpoint):
    def __init__(self,name,addr):
        super().__init__("*"+hex(addr),internal=True)
        self.name=name
    def stop(self):
        sp=reg("rsp")
        n=pending.pop((self.name,sp),None)
        c=counts.setdefault(self.name,{"entries":0,"returns":0,"null":0,"largest":0})
        c["returns"]+=1
        if n is None: log("UNMATCHED_RETURN",self.name,hex(sp))
        if reg("rax")==0:
            c["null"]+=1
            log("NULL_RETURN",self.name,"requested",n,"pc",hex(reg("rip")),json.dumps(counts))
            try: log(gdb.execute("bt 10",to_string=True))
            except gdb.error as exc: log("BT_UNAVAILABLE",exc)
        return False
class Logic(gdb.Breakpoint):
    def stop(self):
        log("LOGIC_ERROR_ENTRY","rdi",hex(reg("rdi")),text_at(reg("rdi")),"rsi",hex(reg("rsi")),text_at(reg("rsi")))
        log("ALLOC_COUNTS",json.dumps(counts),"unmatched_entries",len(pending))
        try: log(gdb.execute("bt 16",to_string=True))
        except gdb.error as exc: log("BT_UNAVAILABLE",exc)
        return False
class Fault(gdb.Breakpoint):
    def stop(self):
        sp=reg("rsp")
        try:
            b=bytes(gdb.selected_inferior().read_memory(sp,24))
            vals=[int.from_bytes(b[i:i+8],"little") for i in (0,8,16)]
            log("FAULT_FRAME",*(hex(v) for v in vals))
        except gdb.MemoryError: log("FAULT_FRAME_UNAVAILABLE")
        log("ALLOC_COUNTS",json.dumps(counts),"unmatched_entries",len(pending))
        return False
refs=[]
for s in sites["allocators"]:
    refs.append(AllocEntry(s["name"],s["entry"],s["arg"]))
    for addr in s["returns"]: refs.append(AllocReturn(s["name"],addr))
refs.append(Logic("*"+hex(sites["logic"]),internal=True))
refs.append(Fault("*"+hex(sites["fault"]),internal=True))
log("BREAKPOINTS_READY",json.dumps(sites))

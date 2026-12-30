#!/usr/bin/env python3
"""Host commissioning witness only; parent MI owns framing, deadlines and commitment."""
import concurrent.futures
import pathlib
import struct
import subprocess
import sys

REQUEST=struct.Struct('<8sQQqIIII')
DESCRIPTOR=struct.Struct('<IIII')
RESPONSE=struct.Struct('<8sQQiiIIIIQQ')
EXPORT=struct.Struct('<IIII')


def request(source, argument=b'', slots=(), gen=1, inv=1, utc=0):
    if isinstance(source,str): source=source.encode('ascii')
    body=REQUEST.pack(b'UMIIN001',gen,inv,utc,len(source),len(argument),len(slots),0)+source+argument
    for kind,name,capacity,data in slots:
        name=name.encode('ascii')
        body+=DESCRIPTOR.pack(kind,len(name),capacity,len(data))+name+data
    return body


def decode(data, slots, gen, inv):
    assert len(data)>=RESPONSE.size
    magic,g,i,rc,prc,n,ne,no,ns,od,ed=RESPONSE.unpack_from(data)
    assert (magic,g,i)==(b'UMIOUT01',gen,inv)
    assert n<=14*1024*1024 and no<=65536 and ns<=65536
    pos=RESPONSE.size
    def take(n):
        nonlocal pos
        assert n<=len(data)-pos
        out=data[pos:pos+n];pos+=n;return out
    result,out,err=take(n),take(no),take(ns)
    expected=[i for i,s in enumerate(slots) if s[0]==3] if rc==0 else []
    assert ne==len(expected)
    exports={}
    for j in expected:
        index,present,length,reserved=EXPORT.unpack(take(EXPORT.size))
        assert index==j and present in (0,1) and not reserved and length<=slots[j][2]
        assert present or not length
        exports[slots[j][1]]=(bool(present),take(length))
    assert pos==len(data)
    return rc,prc,result,out,err,exports,od,ed


def run(exe,source,arg=b'',slots=(),gen=1,inv=1,utc=0):
    p=subprocess.run([str(exe)],input=request(source,arg,slots,gen,inv,utc),capture_output=True,timeout=15)
    assert p.returncode==0,(p.returncode,p.stderr)
    assert not p.stderr,p.stderr
    return decode(p.stdout,slots,gen,inv)


def main():
    exe=pathlib.Path(sys.argv[1] if len(sys.argv)>1 else 'build/native-emulator.elf').resolve()
    slots=[(1,'input/data',3,b'abc'),(2,'work/temp',64,b''),(3,'output/result',64,b''),(3,'output/absent',64,b'')]
    src="""use arg a
s=.stream~new('input/data')
x=s~charin(1,3)
s~close
w=.stream~new('work/temp')
w~charout(x||a)
w~close
w=.stream~new('work/temp')
z=w~charin(1,6)
w~close
o=.stream~new('output/result')
o~charout(z)
o~close
say 'JOB LOG'
return 42
"""
    rc,prc,res,out,err,export,od,ed=run(exe,src,b'XYZ',slots,7,11)
    assert (rc,prc,res,out,err,od,ed)==(0,42,b'42',b'JOB LOG\n',b'',0,0)
    assert export=={'output/result':(True,b'abcXYZ'),'output/absent':(False,b'')}
    print('PASS real native input, working, output and absent slot; job log and return')
    r=run(exe,"j=.json~new\nif j~fromJSON('[1,2,3]')~items<>3 then return 12\nr=.RegularExpression~new('[a-z]+')\nif r~match('abc')<>1 then return 13\nreturn 42\n::requires 'json.cls'\n::requires 'rxregexp.cls'\n")
    assert r[:3]==(0,42,b'42')
    print('PASS standard JSON and regex personality')
    r=run(exe,"return .custom~new~answer\n::requires 'classes/custom.cls'\n",slots=[(1,'classes/custom.cls',len(b'::class custom public\n::method answer\nreturn 42\n'),b'::class custom public\n::method answer\nreturn 42\n')])
    assert r[:3]==(0,42,b'42'),r
    print('PASS provisioned class resource')
    r=run(exe,"o=.stream~new('output/result'); o~charout('partial'); o~close; raise syntax 93.900 array('deliberate')",slots=slots)
    assert r[0]==-93 and r[2]==b'' and r[5]=={} and b'deliberate' in r[4]
    print('PASS failed job suppresses output export and retains error log')
    r=run(exe,"s=.stream~new('input/data'); if s~charout('X')<>1 then return 11; s~close; s=.stream~new('missing'); if s~charout('X')<>1 then return 12; return 42",slots=slots)
    assert r[:3]==(0,42,b'42'),r
    print('PASS ROM input and unprovisioned write refusal')
    good=request('return 42',slots=slots)
    cases=[good[:-1],good+b'x',request('return 42',slots=[(1,'../bad',1,b'x')]),request('return 42',slots=[(1,'input/a',1,b'x'),(3,'input/a',8,b'')]),request('return 42',slots=[(3,'output/a',0,b'')]),request('return 42',gen=0)]
    for bad in cases:
        p=subprocess.run([str(exe)],input=bad,capture_output=True,timeout=15)
        assert p.returncode in (20,21) and not p.stdout,(p.returncode,p.stdout)
    print('PASS 6 malformed request rejection cases')
    # dev39: one frame of 14 MiB each way
    big=b'use arg a; return a~length input()\n::routine input\ns=.stream~new("in"); x=s~charin(1,s~chars); return x~length x~right(3)\n'
    prog=b'/*'+b'x'*5000000+b'*/ '+big
    r=run(exe,prog,b'a'*4000000,[(1,'in',4500000,b'i'*4499997+b'end')])
    assert r[:3]==(0,-1,b'4000000 4500000 end') or r[2]==b'4000000 4500000 end',r[:3]
    r=run(exe,"return copies('0123456789abcdef',851968)")
    assert r[0]==0 and r[2]==b'0123456789abcdef'*851968,(r[0],len(r[2]),r[4][:300])
    p=subprocess.run([str(exe)],input=request('/*'+'x'*14680064+'*/ return 1'),capture_output=True,timeout=15)
    assert p.returncode==20 and not p.stdout,p.returncode
    print('PASS a program of 5 MB, an argument of 4 MB and an input of 4.5 MB in one frame; a result of 13 MiB; a frame over 14 MiB refused')
    def one(i):
        x=run(exe,'use arg x; return x',str(i).encode(),gen=9,inv=i)
        assert x[:3]==(0,i,str(i).encode()),x
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
        list(pool.map(one,range(1,28)))
    print('PASS 27 independent native processes in a six-worker host pool')
    print('PASS emulator commissioning transport; not production ABI2')

if __name__=='__main__':main()

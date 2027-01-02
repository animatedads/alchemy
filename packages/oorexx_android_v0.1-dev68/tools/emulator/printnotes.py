import sys,time; sys.path.insert(0,'/home/claude/emu'); from ui import *
def w(): return [n[1][:80] for n in dump() if n[0] in('TextView','Button') and n[1]]
def wait(f,s):
    t=time.time()
    while time.time()-t<s:
        x=w()
        if x and f(x): return x
        time.sleep(5)
    return None
if any(n[1]=='OK' for n in dump()): tap('OK','Button'); time.sleep(3)
tap('Build server'); time.sleep(1); tap('Open','Button'); print('doc',wait(lambda x:'Save' in x,120) is not None); time.sleep(2)
tap('More...','Button'); x=wait(lambda x:'Print' in x or any('Journal of' in i for i in x),60); print(x)
d=dump(); s=[n for n in d if n[0]=='Spinner' and n[2][1]>0]
if x and 'Print' not in x: sh('input','tap',*mid(s[-1][2])); time.sleep(4)
tap('Print'); time.sleep(3); tap('OK','Button')
t=time.time(); x=wait(lambda x:'Save' not in x and 'OK' not in x or any('Written' in i for i in x) or 'Bluetooth' in x,260); print(round(time.time()-t),x); shot('h7')

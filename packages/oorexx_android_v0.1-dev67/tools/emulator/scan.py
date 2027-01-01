import sys,time,shutil; sys.path.insert(0,'/home/claude/emu'); from ui import *
def lines(): return [n[1] for n in dump() if n[0] in('TextView','Button') and n[1]]
sh('am','start','-n','com.rasenfalcon.scancodes/com.rasenfalcon.oorexx.MainActivity'); print(until('Scan codes',60))
for name in ('p128','pean','plie','pqr'):
    shutil.copy('/tmp/codes/%s.jpg'%name,'/tmp/cam.jpg'); tap('Scan','Button'); t=time.time(); time.sleep(4); l=[]
    while time.time()-t<45:
        l=lines()
        if 'Close' in l: break
        time.sleep(2)
    print(name,round(time.time()-t),l)
    if 'Close' not in l: sh('input','keyevent','BACK'); time.sleep(4); print('back:',lines())
time.sleep(3); shot('g3')

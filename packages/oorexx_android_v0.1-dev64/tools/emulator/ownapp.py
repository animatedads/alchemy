import sys,time; sys.path.insert(0,'/home/claude/emu'); from ui import *
P='com.rasenfalcon.notnotes'
def top(): 
    x=sh('dumpsys','activity','activities'); return [l.strip()[:110] for l in x.split('\n') if 'mResumedActivity' in l]
def launch(): sh('am','start','-W','-n',P+'/com.rasenfalcon.oorexx.MainActivity')
tap('Site Visits'); tap('OK','Button'); time.sleep(20); shot('c1'); show()
print('--- turned'); sh('settings','put','system','accelerometer_rotation','0'); sh('settings','put','system','user_rotation','1'); time.sleep(8)
open('/home/claude/emu/c2.png','wb').write(subprocess.run([A,'exec-out','screencap','-p'],capture_output=True).stdout)
sh('settings','put','system','user_rotation','0'); time.sleep(8); shot('c3')
print('--- home and back'); sh('input','keyevent','HOME'); time.sleep(4); launch(); time.sleep(4); print(top(),sh('pidof',P).strip()); shot('c4')
for i in range(5):
    sh('input','keyevent','BACK'); time.sleep(8); t=top(); print('BACK',i+1,t,'pid',sh('pidof',P).strip(),[n[1] for n in dump() if n[0] in('TextView','Button')][:3])
    if P not in str(t): break
strip('c1','c3','c4')
time.sleep(5); print('--- start again'); t=time.time(); launch(); until('notNotes',120); print('seen after',round(time.time()-t)); show()

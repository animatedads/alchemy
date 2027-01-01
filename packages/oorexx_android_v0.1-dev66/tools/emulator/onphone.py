import sys
from ui import *
F='/data/data/com.rasenfalcon.oorexx/files/rexx'; secs=int(sys.argv[1]); names=sys.argv[2:]
sh('am','force-stop','com.rasenfalcon.oorexx'); sh('sh','-c',f"'echo > {F}/onphone.log; chown $(stat -c %u {F}) {F}/onphone.log'")
sh('am','start','-W','-n','com.rasenfalcon.oorexx/.MainActivity'); until('Type a Rexx',60)
e=[n for n in dump() if n[0]=='EditText'][-1]; sh('input','tap',*mid(e[2])); time.sleep(3)
sh("input text \"call%s'onphone.rex'%s'"+'%s'.join(names)+"'\""); time.sleep(2); sh('input','keyevent','ENTER')
t=time.time(); last=''
while time.time()-t<secs:
    log=sh('cat',F+'/onphone.log')
    if log.count('----- ended')>=len(names): break
    if log==last:
        for c,x,b,d in dump():
            if d.get('resource-id')=='android:id/button1': sh('input','tap',*mid(b)); print('pressed',x); break
    last=log; time.sleep(3)
shot('onphone'); print(log)

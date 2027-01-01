import sys,time; sys.path.insert(0,'/home/claude/emu'); from ui import *
H='com.rasenfalcon.handy'; F='/data/data/com.rasenfalcon.oorexx/files/rexx/'
start(); subprocess.run([A,'push','/tmp/take.rex',F+'take.rex'],capture_output=True); sh('chmod','666',F+'take.rex'); sh('restorecon',F+'take.rex')
typed("call 'take.rex'"); print(console()[-60:])
def go(p): sh('am','start','-W','-n',p+'/com.rasenfalcon.oorexx.MainActivity')
go(H); print('handy',until('Text to ooRexx',120)); tap('Text to ooRexx'); time.sleep(8)
print('front',[n[1] for n in dump() if n[0]=='TextView'][:1]); print(console()[-420:]); shot('f1')
go(H); until('Share PDF',60); tap('Share PDF'); time.sleep(12); show(); shot('f2')
sh('input','keyevent','BACK'); time.sleep(4); print([n[1] for n in dump()][:8]); shot('f3'); sh('input','keyevent','BACK') if not any(n[1]=='Sound' for n in dump()) else None
go(H); time.sleep(4); tap('Sound'); time.sleep(12)
print(sh('cat','/data/data/'+H+'/files/console.txt')[-700:]); print(sh('ls','-laR','/data/data/'+H+'/cache/handed'))
strip('f1','f2','f3')

import sys,time; sys.path.insert(0,'/home/claude/emu'); from ui import *
P='com.rasenfalcon.notnotes'
def go(p): sh('am','start','-W','-n',p+'/com.rasenfalcon.oorexx.MainActivity')
go('com.rasenfalcon.faulty'); print(until('Go on',120)); tap('Go on'); time.sleep(3); shot('d1'); print(until('has stopped',60)); show(); shot('d2')
tap('CLOSE') or tap('Close'); time.sleep(4); print([l for l in sh('dumpsys','activity','activities').split('\n') if 'mResumed' in l])
print(sh('cat','/data/data/com.rasenfalcon.faulty/files/console.txt')[-900:])
go(P); print(until('choose',150)); tap('Site Visits'); tap('OK','Button'); time.sleep(5); shot('d3'); print(until('sign in',150)); fill(0,'abcd12345'); sh('input','keyevent','BACK'); time.sleep(3); shot('d4'); tap('Sign in','Button'); print(until('Site Visits',200)); time.sleep(6); show(); shot('d5')
strip('d1','d2','d3','d4','d5')

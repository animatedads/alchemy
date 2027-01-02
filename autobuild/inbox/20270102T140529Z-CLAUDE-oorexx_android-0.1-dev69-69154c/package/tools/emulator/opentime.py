import sys,time; sys.path.insert(0,'/home/claude/emu'); from ui import *
def cpu(): 
    x=sh("ps -A -o TIME,NAME | grep notnotes").split(); return x[0] if x else '-'
sh('am','force-stop','com.rasenfalcon.notnotes'); sh('am','start','-n','com.rasenfalcon.notnotes/com.rasenfalcon.oorexx.MainActivity'); t=time.time()
print('choose',until('Purchase Requests',240),round(time.time()-t),cpu()); tap('Purchase Requests'); tap('OK','Button'); t=time.time()
print('signin',until('sign in',300),round(time.time()-t),cpu())

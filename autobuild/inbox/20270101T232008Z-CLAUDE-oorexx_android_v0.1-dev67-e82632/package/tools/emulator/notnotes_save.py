from ui import *
import subprocess
subprocess.run(['bash','/tmp/open.sh','notNotes.rxa','25','n1'],stdout=subprocess.DEVNULL); until('choose',150)
tap('Purchase Requests'); time.sleep(2); tap('OK','Button'); until('sign in',150); fill(0,'demo-pass-1'); sh('input','keyevent','BACK'); time.sleep(3); tap('Sign in','Button'); until('notNotes: Purchase',200); time.sleep(4)
tap('New','Button'); until('New Request',60); time.sleep(3)
k=len([n for n in dump() if n[0]=='EditText'])-5
fill(k,'Oak desk'); fill(k+1,'2'); fill(k+2,'150'); sh('input','keyevent','BACK'); time.sleep(3)
sp=[n for n in dump() if n[0]=='Spinner'][-2]; sh('input','tap',*mid(sp[2])); time.sleep(4); tap('Caledonian Office Supply'); time.sleep(3); shot('n2')
tap('Next page','Button'); time.sleep(6); e=[n for n in dump() if n[0]=='EditText']; print([(n[2],n[1]) for n in e][-4:]); fill(len(e)-1,'The old one broke'); sh('input','keyevent','BACK'); time.sleep(3); shot('n2b')
tap('Save','Button'); time.sleep(25); shot('n3'); print([t for c,t,b,d in dump() if t]); strip('n2','n2b','n3')

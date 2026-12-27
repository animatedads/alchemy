import subprocess, os, time, select, socket, re, sys, shutil
base=os.path.expanduser('~/workspace/gddm-tk5'); cwd=os.path.join(base,'tk5/mvs-tk5')
root=os.path.expanduser('~/workspace/mvs-mq')
src=open(os.path.join(base,'gddm/run_gddm.py')).read()
pw=re.search(r"PASSWORD=([A-Za-z0-9]+)",src).group(1)
def asm(name):
    p={'MASD75':f'{root}/diagroot/mvs/asm/MASD75.asm',
       'MASLIVE':f'{root}/diagroot/mvs/asm/MASLIVE.asm',
       'MQ370':f'{root}/mq/mvs/MQ370.asm',
       'MQTEST':f'{root}/mq/mvs/MQTEST.asm',
       'MQSC370':f'{root}/mq/mvs/MQSC370.asm'}[name]
    return open(p).read().rstrip('\n')
def asmstep(step,member):
    return f"""//{step} EXEC PGM=IFOX00,PARM='OBJ,NODECK'
//SYSLIB DD DSN=SYS1.MACLIB,DISP=SHR
//SYSUT1 DD UNIT=SYSDA,SPACE=(CYL,(2,1))
//SYSUT2 DD UNIT=SYSDA,SPACE=(CYL,(2,1))
//SYSUT3 DD UNIT=SYSDA,SPACE=(CYL,(2,1))
//SYSPRINT DD SYSOUT=*
//SYSGO DD DSN=&&O{step},DISP=(NEW,PASS),UNIT=SYSDA,
// SPACE=(TRK,(10,5)),DCB=(RECFM=FB,LRECL=80,BLKSIZE=3120)
//SYSIN DD *
{asm(member)}
/*
"""
job=f"""//MQBUILD JOB (ACCT),'MQ',CLASS=A,MSGCLASS=A,USER=HERC01,
// PASSWORD={pw},MSGLEVEL=(1,1)
"""
for step,m in [('ASM75','MASD75'),('ASMLIVE','MASLIVE'),('ASMMQ','MQ370'),('ASMTST','MQTEST'),('ASMSC','MQSC370')]:
    job+=asmstep(step,m)
job+="""//LINK EXEC PGM=IEWL,PARM='LIST,XREF'
//SYSLMOD DD DSN=&&LOAD,DISP=(NEW,PASS),UNIT=SYSDA,
// SPACE=(TRK,(10,5,10)),DCB=(DSORG=PO,RECFM=U,BLKSIZE=6144)
//OASM75 DD DSN=&&OASM75,DISP=SHR
//OASMLIVE DD DSN=&&OASMLIVE,DISP=SHR
//OASMMQ DD DSN=&&OASMMQ,DISP=SHR
//OASMTST DD DSN=&&OASMTST,DISP=SHR
//OASMSC DD DSN=&&OASMSC,DISP=SHR
//SYSPRINT DD SYSOUT=*
//SYSLIN DD *
 INCLUDE OASM75
 INCLUDE OASMLIVE
 ENTRY MASLIVE
 NAME MASLIVE(R)
 INCLUDE OASM75
 INCLUDE OASMMQ
 INCLUDE OASMTST
 ENTRY MQTEST
 NAME MQTEST(R)
 INCLUDE OASM75
 INCLUDE OASMMQ
 INCLUDE OASMSC
 ENTRY MQSC370
 NAME MQSC370(R)
/*
//RUNLIVE EXEC PGM=MASLIVE
//STEPLIB DD DSN=&&LOAD,DISP=SHR
//SYSPRINT DD SYSOUT=*
//SYSUDUMP DD SYSOUT=*
//RUNMQ EXEC PGM=MQTEST
//STEPLIB DD DSN=&&LOAD,DISP=SHR
//SYSPRINT DD SYSOUT=*
//SYSUDUMP DD SYSOUT=*
//RUNSC EXEC PGM=MQSC370
//STEPLIB DD DSN=&&LOAD,DISP=SHR
//SYSPRINT DD SYSOUT=*
//SYSUDUMP DD SYSOUT=*
//SYSIN DD *
DISPLAY QMGR
DISPLAY QUEUE(SHOP.ORDERS)
DEFINE QLOCAL(SHOP.REPLIES) MAXDEPTH(50) REPLACE
DISPLAY QUEUE(SHOP.REPLIES)
DELETE QLOCAL(SHOP.REPLIES)
ALTER QLOCAL(SHOP.ORDERS) MAXDEPTH(5)
/*
//"""
open('/tmp/mqjob.jcl','w').write(job)
print('>>>jcl cards',job.count('\n'),flush=True)
# MQ gateway, durable store, stays up for all clients
store='/tmp/mas-mq-live'
if os.environ.get('MQ_FRESH')=='1': shutil.rmtree(store,ignore_errors=True)
os.makedirs(store,exist_ok=True)
env=dict(os.environ,REXX_PATH=':'.join([
  f'{root}/mq/host',f'{root}/mas/HOST/src',f'{root}/deps/qf/src',
  os.path.expanduser('~/workspace/alchemyos4-test/deps/packages/alchemy_objects_v0.8/src'),
  os.path.expanduser('~/workspace/alchemyos4-test/deps/packages/oorexx_crypto_v0.1/src'),
  os.path.expanduser('~/workspace/oorexx-local/bin')]))
gw=subprocess.Popen([os.path.expanduser('~/workspace/oorexx-local/bin/rexx'),
  f'{root}/mq/host/mq-gateway.rex','37075',store,'ALCH','0'],
  env=env,stdout=open('/tmp/mq-gateway-live.log','wb'),stderr=subprocess.STDOUT)
for _ in range(40):
    r=subprocess.run(['ss','-ltn'],capture_output=True,text=True)
    if '127.0.0.1:37075' in r.stdout: break
    time.sleep(0.5)
print('>>>mq gateway listening 37075 store',store,flush=True)
env2=dict(os.environ,HERCULES_RC='scripts/ipl.rc')
log=open(f'{root}/mq-boot.log','wb')
p=subprocess.Popen([os.path.join(base,'hercules-install/bin/hercules'),'-d','-f','conf/tk5.cnf'],
  cwd=cwd,env=env2,stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
buf=b'';start=time.time();stage=0;submitted=0
def send(x): print('>>>',x,flush=True);p.stdin.write((x+'\n').encode());p.stdin.flush()
while time.time()-start<420:
    r,_,_=select.select([p.stdout],[],[],1)
    if r:
        chunk=os.read(p.stdout.fileno(),65536)
        if not chunk: break
        log.write(chunk);log.flush();buf+=chunk
    if stage==0 and b'system initialization complete' in buf:
        print('>>>MVS UP',round(time.time()-start),flush=True);stage=1;time.sleep(5)
        s=socket.create_connection(('127.0.0.1',3505),timeout=10)
        s.sendall(job.encode('ascii'));s.close()
        print('>>>submitted MQBUILD',len(job),flush=True);submitted=time.time()
    if stage==1 and b'$HASP395 MQBUILD' in buf and time.time()-submitted>10:
        print('>>>job ended',round(time.time()-submitted),flush=True);stage=2;time.sleep(3)
        send('script scripts/shutdown');submitted=time.time()
    if stage==1 and time.time()-submitted>240:
        print('>>>timeout job',flush=True);stage=2;send('script scripts/shutdown');submitted=time.time()
    if stage==2 and (b'HASP085' in buf or time.time()-submitted>90):
        stage=3;time.sleep(3);send('script scripts/poweroff');submitted=time.time()
    if stage==3 and time.time()-submitted>40:
        stage=4;send('quit');submitted=time.time()
    if stage==4 and time.time()-submitted>15: break
    if p.poll() is not None: break
print('>>>hercules',p.poll(),'stage',stage,'elapsed',round(time.time()-start),flush=True)
if p.poll() is None:
    try: send('quit');p.wait(timeout=15)
    except Exception: p.kill()
print('>>>gateway poll',gw.poll(),flush=True)
if gw.poll() is None: gw.kill()

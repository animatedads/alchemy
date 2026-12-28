import subprocess, os, time, select, socket, sys
base=os.path.expanduser('~/workspace/gddm-tk5'); cwd=os.path.join(base,'tk5/mvs-tk5')
gddm=open(os.path.join(base,'gddm/GDDM370.asm')).read().rstrip('\n')
test=open(os.path.join(base,'gddm/GDDMTEST.asm')).read().rstrip('\n')
build=f"""//GDDMBLD JOB (ACCT),'GDDM',CLASS=A,MSGCLASS=A,USER=HERC01,
// PASSWORD=CUL8TR,MSGLEVEL=(1,1)
//ALLOC EXEC PGM=IEFBR14
//DD1 DD DSN=HERC01.GDDM.LOADLIB,DISP=(MOD,CATLG),UNIT=SYSDA,
// SPACE=(TRK,(5,5,10)),DCB=(DSORG=PO,RECFM=U,BLKSIZE=3120)
//ASM EXEC PGM=IFOX00,PARM='OBJ,NODECK'
//SYSLIB DD DSN=SYS1.MACLIB,DISP=SHR
//SYSUT1 DD UNIT=SYSDA,SPACE=(CYL,(2,1))
//SYSUT2 DD UNIT=SYSDA,SPACE=(CYL,(2,1))
//SYSUT3 DD UNIT=SYSDA,SPACE=(CYL,(2,1))
//SYSPRINT DD SYSOUT=*
//SYSGO DD DSN=&&OBJ,DISP=(NEW,PASS),UNIT=SYSDA,
// SPACE=(TRK,(5,5)),DCB=(RECFM=FB,LRECL=80,BLKSIZE=3120)
//SYSIN DD *
{gddm}
/*
//LINK EXEC PGM=IEWL,PARM='LIST,LET'
//SYSLMOD DD DSN=HERC01.GDDM.LOADLIB(GDDM370),DISP=SHR
//SYSUT1 DD UNIT=SYSDA,SPACE=(CYL,(2,1))
//SYSPRINT DD SYSOUT=*
//SYSLIN DD DSN=&&OBJ,DISP=(OLD,DELETE)
//
"""
testjob=f"""//GDDMTST JOB (ACCT),'GDDM',CLASS=A,MSGCLASS=A,USER=HERC01,
// PASSWORD=CUL8TR,MSGLEVEL=(1,1)
//ASM EXEC PGM=IFOX00,PARM='OBJ,NODECK'
//SYSLIB DD DSN=SYS1.MACLIB,DISP=SHR
//SYSUT1 DD UNIT=SYSDA,SPACE=(CYL,(2,1))
//SYSUT2 DD UNIT=SYSDA,SPACE=(CYL,(2,1))
//SYSUT3 DD UNIT=SYSDA,SPACE=(CYL,(2,1))
//SYSPRINT DD SYSOUT=*
//SYSGO DD DSN=&&OBJ,DISP=(NEW,PASS),UNIT=SYSDA,
// SPACE=(TRK,(5,5)),DCB=(RECFM=FB,LRECL=80,BLKSIZE=3120)
//SYSIN DD *
{test}
/*
//LINK EXEC PGM=IEWL,PARM='LIST,LET'
//SYSLMOD DD DSN=HERC01.GDDM.LOADLIB(GDDMTEST),DISP=SHR
//SYSLIB DD DSN=HERC01.GDDM.LOADLIB,DISP=SHR
//SYSUT1 DD UNIT=SYSDA,SPACE=(CYL,(2,1))
//SYSPRINT DD SYSOUT=*
//SYSLIN DD *
 INCLUDE SYSLIB(GDDM370)
 ENTRY GDDMTEST
 NAME GDDMTEST(R)
/*
//RUN EXEC PGM=GDDMTEST
//STEPLIB DD DSN=HERC01.GDDM.LOADLIB,DISP=SHR
//SYSPRINT DD SYSOUT=*
//SYSOUT DD SYSOUT=*
//SYSABEND DD SYSOUT=*
//
"""
# SYSLIN for link needs object too: prepend via DD concatenation not possible with instream; use separate approach below
testjob=testjob.replace("""//SYSLIN DD *
 INCLUDE SYSLIB(GDDM370)""","""//SYSLIN DD DSN=&&OBJ,DISP=(OLD,DELETE)
// DD *
 INCLUDE SYSLIB(GDDM370)""")
env=dict(os.environ,HERCULES_RC='scripts/ipl.rc')
log=open(os.path.join(base,'gddm/gddm-boot.log'),'wb')
p=subprocess.Popen([os.path.join(base,'hercules-install/bin/hercules'),'-d','-f','conf/tk5.cnf'],cwd=cwd,env=env,stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
buf=b'';start=time.time();stage=0;submitted=0
def send(s): print('>>>',s,flush=True);p.stdin.write((s+'\n').encode());p.stdin.flush()
def submit(job,name):
    s=socket.create_connection(('127.0.0.1',3505),timeout=10)
    s.sendall(job.encode('ascii'));s.close();print('>>>submitted',name,len(job),flush=True)
def tn3270_check():
    # ooRexx terminal machine v0.22-candidate18 semantic probe, twice:
    # field-location snapshot + clean close, then fresh connection proof.
    env2=dict(os.environ,REXX_PATH=os.path.join(base,'terminal-machine/src'))
    for n in (1,2):
        r=subprocess.run([os.path.expanduser('~/workspace/oorexx-local/bin/rexx'),
            os.path.join(base,'terminal-machine/tools/hercules_tn3270_semantic_probe.rex'),
            '127.0.0.1','3270','10'],capture_output=True,text=True,env=env2,timeout=60)
        print(f'>>>TM probe{n} rc={r.returncode}',flush=True)
        print('\n'.join(r.stdout.splitlines()[:6]),flush=True)
        if r.stderr: print('>>>TM stderr',r.stderr[:500],flush=True)
        time.sleep(2)
    # fallback if probe cannot run (candidate18 missing AlchemyObject.cls)
    for n in (1,2):
        s=socket.create_connection(('127.0.0.1',3270),timeout=5);s.settimeout(2);data=b''
        for _ in range(8):
            try:c=s.recv(8192)
            except Exception:break
            if not c:break
            data+=c
            if b'\xff\xfd\x18' in data:s.sendall(b'\xff\xfb\x18\xff\xfb\x00\xff\xfb\x19');data=data.replace(b'\xff\xfd\x18',b'')
            if b'\xff\xfa\x18\x01' in data:s.sendall(b'\xff\xfa\x18\x00IBM-3278-2-E\xff\xf0');data=data.replace(b'\xff\xfa\x18\01',b'')
            if len(data)>1000:break
        print(f'>>>TN3270 fallback conn{n} bytes={len(data)}',flush=True)
        s.close();print(f'>>>TN3270 fallback conn{n} closed cleanly',flush=True);time.sleep(2)
while time.time()-start<900:
    r,_,_=select.select([p.stdout],[],[],1)
    if r:
        chunk=os.read(p.stdout.fileno(),65536)
        if not chunk:break
        log.write(chunk);log.flush();buf+=chunk
    if stage==0 and b'system initialization complete' in buf:
        print('>>>MVS UP',round(time.time()-start),flush=True);stage=1;time.sleep(5);submit(build,'GDDMBLD');submitted=time.time()
    if stage==1 and time.time()-submitted>90:
        stage=2;submit(testjob,'GDDMTST');submitted=time.time()
    if stage==2 and time.time()-submitted>90:
        stage=3;tn3270_check();send('script scripts/shutdown')
    if stage==3 and (b'HASP085' in buf or b'IEE334I' in buf):
        stage=4;time.sleep(5);send('script scripts/poweroff');submitted=time.time()
    if stage==4 and time.time()-submitted>45:
        stage=5;send('quit')
    if p.poll() is not None:break
print('>>>exit',p.poll(),'stage',stage,'elapsed',round(time.time()-start),flush=True)
if p.poll() is None:
    try:send('quit');p.wait(timeout=30)
    except Exception:p.kill()
print('>>>final',p.poll(),flush=True)

import subprocess, os, time, select, socket, re, sys, shutil
base = os.path.expanduser('~/workspace/gddm-tk5')
cwd = os.path.expanduser('~/workspace/mvs-mq/db2/tk5')
root = os.path.expanduser('~/workspace/mvs-mq')
src = open(os.path.join(base, 'gddm/run_gddm.py')).read()
pw = re.search(r"PASSWORD=([A-Za-z0-9]+)", src).group(1)
def asm(p): return open(p).read().rstrip('\n')
def asmstep(step, path):
    return f"""//{step} EXEC PGM=IFOX00,PARM='OBJ,NODECK'
//SYSLIB DD DSN=SYS1.MACLIB,DISP=SHR
//SYSUT1 DD UNIT=SYSDA,SPACE=(CYL,(2,1))
//SYSUT2 DD UNIT=SYSDA,SPACE=(CYL,(2,1))
//SYSUT3 DD UNIT=SYSDA,SPACE=(CYL,(2,1))
//SYSPRINT DD SYSOUT=*
//SYSGO DD DSN=&&O{step},DISP=(NEW,PASS),UNIT=SYSDA,
// SPACE=(TRK,(10,5)),DCB=(RECFM=FB,LRECL=80,BLKSIZE=3120)
//SYSIN DD *
{asm(path)}
/*
"""
job = f"""//DBBUILD JOB (ACCT),'DB2',CLASS=A,MSGCLASS=A,USER=HERC01,
// PASSWORD={pw},MSGLEVEL=(1,1)
"""
job += asmstep('ASM75', f'{root}/diagroot/mvs/asm/MASD75.asm')
# witness port 37076: other agent holds 37075; patch CBPORT in copy
db370 = asm(f'{root}/db2/mvs/DB370.asm').replace("X'90D3'", "X'90D4'")
open('/tmp/DB370-37076.asm','w').write(db370)
job += asmstep('ASMDB', '/tmp/DB370-37076.asm')
job += asmstep('ASMTST', f'{root}/db2/mvs/DBTEST.asm')
job += asmstep('ASMCMD', f'{root}/db2/mvs/DB2CMD370.asm')
job += """//LINK EXEC PGM=IEWL,PARM='LIST,XREF'
//SYSLMOD DD DSN=&&LOAD,DISP=(NEW,PASS),UNIT=SYSDA,
// SPACE=(TRK,(10,5,10)),DCB=(DSORG=PO,RECFM=U,BLKSIZE=6144)
//OASM75 DD DSN=&&OASM75,DISP=SHR
//OASMDB DD DSN=&&OASMDB,DISP=SHR
//OASMTST DD DSN=&&OASMTST,DISP=SHR
//OASMCMD DD DSN=&&OASMCMD,DISP=SHR
//SYSPRINT DD SYSOUT=*
//SYSLIN DD *
 INCLUDE OASM75
 INCLUDE OASMDB
 INCLUDE OASMTST
 ENTRY DBTEST
 NAME DBTEST(R)
 INCLUDE OASM75
 INCLUDE OASMDB
 INCLUDE OASMCMD
 ENTRY DB2CMD
 NAME DB2CMD(R)
/*
//RUNDB EXEC PGM=DBTEST
//STEPLIB DD DSN=&&LOAD,DISP=SHR
//SYSPRINT DD SYSOUT=*
//SYSUDUMP DD SYSOUT=*
//RUNCMD EXEC PGM=DB2CMD
//STEPLIB DD DSN=&&LOAD,DISP=SHR
//SYSPRINT DD SYSOUT=*
//SYSUDUMP DD SYSOUT=*
//SYSIN DD *
SELECT ID, NAME, QTY FROM SHOP ORDER BY ID
INSERT INTO SHOP VALUES (4,'FIGS',3)
SELECT COUNT(*) FROM SHOP
COMMIT
/*
"""
open('/tmp/dbjob.jcl', 'w').write(job)
print('>>>jcl cards', job.count('\n'), flush=True)
store = '/tmp/mas-mq-db2live'; dbroot = '/tmp/mas-db2-live'
if os.environ.get('DB2_FRESH') == '1':
    shutil.rmtree(store, ignore_errors=True); shutil.rmtree(dbroot, ignore_errors=True)
os.makedirs(store, exist_ok=True); os.makedirs(dbroot, exist_ok=True)
env = dict(os.environ, LD_LIBRARY_PATH=f'{root}/db2/deps/rexxsql/build:/tmp/sqlite-inc', REXX_PATH=':'.join([
    f'{root}/db2/host', f'{root}/db2/deps/rexxsql/src', f'{root}/mq/host',
    f'{root}/mas/HOST/src', f'{root}/deps/qf/src',
    os.path.expanduser('~/workspace/ibm4361-test/deps/alchemy_objects_v0.8/src'),
    os.path.expanduser('~/workspace/ibm4361-test/deps/oorexx_crypto_v0.8.3/src'),
    os.path.expanduser('~/workspace/oorexx-local/bin')]))
def start_gw(logname):
    return subprocess.Popen([os.path.expanduser('~/workspace/oorexx-local/bin/rexx'),
        f'{root}/db2/host/db2-gateway.rex', '37076', store, 'ALCH', dbroot, 'ALCH', '0'],
        env=env, stdout=open(logname, 'wb'), stderr=subprocess.STDOUT)
gw = start_gw('/tmp/db2-gateway-live.log')
for _ in range(40):
    r = subprocess.run(['ss', '-ltn'], capture_output=True, text=True)
    if '127.0.0.1:37076' in r.stdout: break
    time.sleep(0.5)
print('>>>db2 gateway listening 37076', flush=True)
env2 = dict(os.environ, HERCULES_RC='scripts/ipl.rc', CNSLPORT='3271', RDRPORT='3506')
log = open(f'{root}/db2/db2-boot.log', 'wb')
p = subprocess.Popen([os.path.join(base, 'hercules-install/bin/hercules'), '-d', '-f', 'conf/tk5.cnf'],
    cwd=cwd, env=env2, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
buf = b''; start = time.time(); stage = 0; submitted = 0
def send(x):
    print('>>>', x, flush=True); p.stdin.write((x + '\n').encode()); p.stdin.flush()
while time.time() - start < 600:
    r, _, _ = select.select([p.stdout], [], [], 1)
    if r:
        chunk = os.read(p.stdout.fileno(), 65536)
        if not chunk: break
        log.write(chunk); log.flush(); buf += chunk
    if stage == 0 and b'system initialization complete' in buf:
        print('>>>MVS UP', round(time.time() - start), flush=True); stage = 1; time.sleep(5)
        s = socket.create_connection(('127.0.0.1', 3506), timeout=10)
        s.sendall(job.encode('ascii')); s.close()
        print('>>>submitted DBBUILD', len(job), flush=True); submitted = time.time()
    if stage == 1 and b'$HASP395 DBBUILD' in buf and time.time() - submitted > 10:
        print('>>>job ended', round(time.time() - submitted), flush=True); stage = 2; time.sleep(3)
        send('script scripts/shutdown'); submitted = time.time()
    if stage == 1 and time.time() - submitted > 300:
        print('>>>timeout job', flush=True); stage = 2; send('script scripts/shutdown'); submitted = time.time()
    if stage == 2 and (b'HASP085' in buf or time.time() - submitted > 90):
        stage = 3; time.sleep(3); send('script scripts/poweroff'); submitted = time.time()
    if stage == 3 and time.time() - submitted > 40:
        stage = 4; send('quit'); submitted = time.time()
    if stage == 4 and time.time() - submitted > 15: break
    if p.poll() is not None: break
print('>>>hercules', p.poll(), 'stage', stage, 'elapsed', round(time.time() - start), flush=True)
if p.poll() is None:
    try: send('quit'); p.wait(timeout=15)
    except Exception: p.kill()
# persistence: restart gateway, read SHOP from host side
if gw.poll() is None: gw.kill(); gw.wait()
time.sleep(2)
gw2 = start_gw('/tmp/db2-gateway-restart.log')
for _ in range(40):
    r = subprocess.run(['ss', '-ltn'], capture_output=True, text=True)
    if '127.0.0.1:37076' in r.stdout: break
    time.sleep(0.5)
sys.path.insert(0, f'{root}/mq/tests')
from mq_client import Client, char, bytesv, handle
import struct
c = Client(37076)
c.call(1, char('NAME', 'PERSIST'))
op, st, rs, v = c.call(4368, char('NAME', 'ALCH'))
conn = v['HANDLE']
op, st, rs, v = c.call(4369, handle('HANDLE', conn) + bytesv('SQL', b'SELECT ID, NAME, QTY FROM SHOP ORDER BY ID'))
print('>>>PERSISTENCE after gateway restart ROWDATA', v.get('ROWDATA'), flush=True)
c.call(19); c.close()
if gw2.poll() is None: gw2.kill()
print('>>>done', flush=True)

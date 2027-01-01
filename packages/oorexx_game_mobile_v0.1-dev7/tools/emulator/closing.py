"""closing.py LABEL FILE.rxa NAME: opens it, lets it run, closes its window by the X, prints what the console says.
Architecture: Tom Dyer.  Coding: Claude (Opus 5.6)."""
import sys,subprocess,time
sys.path.insert(0,'/home/claude/alchemy/packages/oorexx_android_v0.1-dev63/tools/emulator')
import ui
from ui import *
def dump():
    for _ in range(6):
        try: return ui.dump()
        except Exception: time.sleep(4)
    return []
P='com.rasenfalcon.oorexx'; D='/data/data/'+P+'/files'; label,f,g=sys.argv[1:4]
def adb(*a): return subprocess.run([A,*a],capture_output=True,text=True)
sh('am','force-stop',P); adb('push',f,f'/data/local/tmp/{g}.rxa')
sh('sh','-c',f"'mkdir -p {D}/in; cp /data/local/tmp/{g}.rxa {D}/in/; chown -R $(stat -c %u {D}) {D}/in; restorecon -R {D}/in'")
sh('am','start','-W','-a','android.intent.action.VIEW','-d',f'file://{D}/in/{g}.rxa','-n',P+'/.MainActivity')
up=False
for _ in range(40):
    if any(n[1]==g for n in dump()): up=True; break
    time.sleep(3)
time.sleep(8); subprocess.run(['sh','-c',f'adb exec-out screencap -p > /home/claude/emu/close_{label}.png']); sh('input','tap','688','171'); time.sleep(12)
t=[n[1] for n in dump() if len(n[1])>60]; print(label,g,'up' if up else 'NOT UP','| console:',(t[-1][-420:] if t else '-').replace('\n','\n   '),flush=True)

"""play.py TAG GAME...: (PLAY_WASM=1: the WASM display, whose window is higher up) each .rxa opened in the app on the emulator, touched, pictured.
Architecture: Tom Dyer.  Coding: Claude (Opus 5.6); ui.py: Claude (Opus 5.6), lane oorexx-android."""
import os,sys,subprocess,time
sys.path.insert(0,'/home/claude/alchemy/packages/oorexx_android_v0.1-dev60/tools/emulator')
import ui
from ui import *
_d=ui.dump
def dump():
    for _ in range(6):
        try: return _d()
        except Exception: time.sleep(4)
    return []
P='com.rasenfalcon.oorexx'; D='/data/data/'+P+'/files'
def adb(*a): return subprocess.run([A,*a],capture_output=True,text=True)
def swipe(x0,y0,x1,y1,ms): sh('input','swipe',*map(str,(x0,y0,x1,y1,ms)))
tag=sys.argv[1]
for g in sys.argv[2:]:
    sh('am','force-stop',P); adb('logcat','-c')
    adb('push',f'/home/claude/game/pkg/dist/{g}.rxa',f'/data/local/tmp/{g}.rxa')
    sh('sh','-c',f"'mkdir -p {D}/in; cp /data/local/tmp/{g}.rxa {D}/in/; chown -R $(stat -c %u {D}) {D}/in; restorecon -R {D}/in'")
    sh('am','start','-W','-a','android.intent.action.VIEW','-d',f'file://{D}/in/{g}.rxa','-n',P+'/.MainActivity')
    t=time.time(); ok=False
    while time.time()-t<150:
        x=dump()
        if any(n[1]==g for n in x): ok=True; break
        time.sleep(3)
    print(g,'window up' if ok else 'NO WINDOW',round(time.time()-t),'s'); time.sleep(6)
    for w in (((200,600,560,600),(360,760,360,420),(500,700,260,450)) if os.environ.get('PLAY_WASM') else ((200,1000,600,1000),(600,1000,250,900),(300,1100,560,700))): swipe(*w,1500); time.sleep(1)
    shot(f'{tag}_{g}'); swipe(360,1000,360,700,300); time.sleep(3); shot(f'{tag}_{g}2')
    lines=[n[1] for n in dump() if len(n[1])>60]; print('  console:',(lines[-1][-500:] if lines else '-').replace('\n','\n    '))
    c=adb('logcat','-d').stdout; print('  crash lines:',[l[:150] for l in c.splitlines() if 'FATAL' in l or 'AndroidRuntime: ' in l and 'Exception' in l][:4])

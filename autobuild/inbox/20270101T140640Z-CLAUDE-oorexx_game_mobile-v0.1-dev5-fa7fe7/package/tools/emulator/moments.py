"""moments.py TAG: with a game running: leave and return, turn, halt.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6)."""
import sys; sys.argv=[sys.argv[0],sys.argv[1]]; exec(open('/home/claude/emu/play.py').read().split("tag=sys.argv")[0])
from PIL import Image,ImageChops
T=sys.argv[1]
def moves():
    shot('m1'); time.sleep(3); shot('m2')
    a,b=[Image.open(f'/home/claude/emu/m{i}.png').convert('L') for i in (1,2)]
    h=int(a.height*.15); return ImageChops.difference(a.crop((0,h,a.width,a.height-10)),b.crop((0,h,a.width,a.height-10))).getbbox() is not None
print('playing:',moves())
sh('input','keyevent','HOME'); time.sleep(12); sh('am','start','-W','-n',P+'/.MainActivity'); time.sleep(10)
print('after leaving and returning:',moves()); shot(T+'_back')
sh('settings','put','system','accelerometer_rotation','0'); sh('settings','put','system','user_rotation','1'); time.sleep(20)
print('turned:',moves()); shot(T+'_turned')
sh('settings','put','system','user_rotation','0'); time.sleep(20); print('upright again:',moves()); shot(T+'_up')
x=[n for n in dump() if n[1].upper()=='HALT']; sh('input','tap',*mid(x[0][2])); t=time.time()
while time.time()-t<60:
    if not moves(): break
print('still after HALT within',round(time.time()-t),'s (each look takes some seconds)'); time.sleep(6)
c=[n for n in dump() if n[1]=='CONSOLE' or n[1]=='Console']; sh('input','tap',*mid(c[0][2])); time.sleep(5); shot(T+'_halt')
print([n[1][-900:] for n in dump() if len(n[1])>80][-1:])

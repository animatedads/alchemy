from ui import *
import subprocess
def press(*ids):
    for _ in range(10):
        for c,t,b,d in dump():
            if any(i in d.get('resource-id','') for i in ids): sh('input','tap',*mid(b)); return t
        time.sleep(2)
    return 'NO BOX'
def tail(n=500): time.sleep(5); print(console()[-n:]); print('------')
start(); typed("call 'access.rex'"); time.sleep(4)
typed("CONTACTS"); time.sleep(4); shot('a1'); print('pressed',press('permission_deny_button')); tail(260)
typed("CONTACTS"); time.sleep(4); print('pressed',press('permission_allow_button')); tail(160)
typed("LOCATION"); time.sleep(4); shot('a2'); print('pressed',press('permission_allow_foreground_only_button')); tail(160)
typed("LOCATION_FINE"); time.sleep(4); print('pressed',press('permission_allow_foreground_only_button')); tail(160)
subprocess.run([A,'emu','geo','fix','-4.4239','55.8456'])
typed("SHOW"); time.sleep(12); tail(420)
typed("FILES"); time.sleep(8); shot('a3'); show()
strip('a1','a2','a3')

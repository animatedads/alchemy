#!/bin/bash
# hearmusic.sh PROVIDER_PATH [PROGRAM]: records hearmusic.rex (or PROGRAM) from a PulseAudio null sink "test": how long each layer lasted, and how far apart they began.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.  A test aid: needs numpy.
parec -d test.monitor --format=s16le --rate=44100 --channels=2 > /tmp/heardm.raw & P=$!
sleep 0.5; REXX_PATH=$REXX_PATH:$1 PYTHONPATH=$1 timeout 60 rexx "$(dirname "$0")/${2:-hearmusic.rex}" 2>&1 | grep -v 'Picked up'; sleep 0.5; kill $P
python3 - <<'P'
import numpy as np
a=np.fromfile('/tmp/heardm.raw','<i2').reshape(-1,2)/32768
def span(x,hz):
    n=882; t=np.arange(n)/44100; w=np.exp(-2j*np.pi*hz*t)*2/n
    e=np.array([abs((x[i:i+n]*w).sum()) for i in range(0,len(x)-n,n)]); k=np.where(e>.05)[0]; return (len(k)*.02, e.max()) if len(k) else (0,e.max())
for c,hz,name in ((0,440,'left '),(1,660,'right')): s,l=span(a[:,c],hz); print(f'{name} layer: {s:.2f} s of 2.00, level {l:.2f}')
on=[int(np.argmax(np.abs(a[:,c])>.004)) for c in (0,1)]; print('begun', abs(on[0]-on[1]), 'samples apart,', round(abs(on[0]-on[1])/44.1,2), 'ms')
P

#!/bin/bash
# hear.sh PROVIDER_PATH [PROGRAM]: records what PROGRAM (hear.rex) plays on a PulseAudio null sink "test" and measures it.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.  A test aid: needs numpy.
parec -d test.monitor --format=s16le --rate=44100 --channels=2 > /tmp/heard.raw & P=$!
sleep 0.5; REXX_PATH=$REXX_PATH:$1 PYTHONPATH=$1 timeout 60 rexx "$(dirname "$0")/${2:-hear.rex}" 2>&1 | grep -v 'Picked up'; sleep 0.5; kill $P
python3 - <<'P'
import numpy as np
a=np.fromfile('/tmp/heard.raw','<i2').reshape(-1,2)/32768; n=4410; runs=[]; on=None
e=np.array([np.abs(a[i:i+n]).max() for i in range(0,len(a),n)])
for i,v in enumerate(list(e)+[0]):
    if v>0.01 and on is None: on=i
    if v<=0.01 and on is not None: runs.append((on*n,i*n)); on=None
for s,t in runs:
    x=a[s:t]; rms=np.sqrt((x**2).mean(0)); f=np.abs(np.fft.rfft(x.sum(1)*np.hanning(len(x)))); hz=np.fft.rfftfreq(len(x),1/44100)
    pk=[]; g=f.copy()
    for _ in range(2):
        k=g.argmax(); 
        if g[k]>f.max()*0.3: pk.append(round(hz[k]))
        g[np.abs(hz-hz[k])<60]=0
    print(f"heard {s/44100:5.1f}s for {(t-s)/44100:.1f}s  Hz {sorted(pk)}  left {rms[0]:.3f} right {rms[1]:.3f}")
P

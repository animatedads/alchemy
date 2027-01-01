#!/usr/bin/env python3
"""hearpack.py RECORDING.raw PACK LOG -- finds every two-bar part of game music in a recording (44100 Hz, 16 bits, stereo) and says when it really began,
how far that is from where the bar should be, and whether its tail is there under the next part.  Needs numpy, which does the correlations.
Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0."""
import sys, wave, numpy as np
raw, pack, log = sys.argv[1:4]; R = 44100
a = np.fromfile(raw, '<i2'); a = a[:len(a) // 2 * 2].reshape(-1, 2).astype(float) / 32768; rec = a.mean(1)
mood = {}; files = {}
for l in open(pack + '/pack.txt'):
    w = l.split()
    if w[0] == 'mood': mood[w[1]] = (float(w[7]), float(w[3]))
    if w[0] == 'layer': files[w[1], int(w[3]), int(w[4])] = w[5]
def load(f):
    w = wave.open(f'{pack}/{f}'); x = np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(float) / 32768
    return np.interp(np.arange(len(x) * 2) / 2, np.arange(len(x)), x)
def find(x, lo, hi):                       # best place of x in rec between two samples, and how alike (0 to 1)
    lo = max(0, lo); seg = rec[lo:hi + len(x)]; n = 1 << int(np.ceil(np.log2(len(seg) + len(x))))
    c = np.fft.irfft(np.fft.rfft(seg, n) * np.conj(np.fft.rfft(x, n)), n)[:max(1, min(hi - lo, len(seg) - len(x) // 2))]
    e = np.concatenate([[0], np.cumsum(seg ** 2)]); idx = np.arange(len(c)); en = np.sqrt(np.maximum(e[np.minimum(idx + len(x), len(seg))] - e[idx], 1e-9) * (x ** 2).sum())
    k = int(np.argmax(c / en)); return lo + k, c[k] / en[k]
plays = []; marks = []
for l in open(log):
    w = l.split()
    if w[1] == 'play':
        m, s, r = w[2], int(w[3]), int(w[5]); n = 2 if mood[m][1] > .7 else 3; plays.append([float(w[0]), m, s, (r - 1) % n + 1])
    else: marks.append((float(w[0]), ' '.join(w[1:5])))
# when did the log's clock begin?  Every part says where it fits best; the time most agree on is it
votes = []
for t, m, s, v in plays[:25]:
    k, q = find(load(files[m, v, s])[:int(min(mood[m][0], 4) * R)], 0, len(rec) - R); votes.append((k / R - t, q))
off = max((sum(q for o, q in votes if abs(o - c) < .1), c) for c, _ in votes); agree = sum(abs(o - off[1]) < .1 for o, _ in votes); off = float(np.median([o for o, _ in votes if abs(o - off[1]) < .1]))
print(f'the music began {off:.3f} s into the recording: {agree} of {len(votes)} parts agree'); out = []
for t, m, s, v in plays:
    x = load(files[m, v, s]); d = mood[m][0]; body = x[:int(min(d, 4) * R)]
    k, q = find(body, int((t + off - .7) * R), int((t + off + .7) * R))
    out.append((t, m, s, v, k, q, x, d))
errs = []; tails = []; lost = 0
for i, (t, m, s, v, k, q, x, d) in enumerate(out):
    line = f'{t:7.2f} {m:8}{s} v{v}  begun {k / R:8.3f} s  alike {q:.2f}'
    cut = i + 1 < len(out) and any(t < tt < out[i + 1][0] + .05 and not w.startswith('mood') and 'PICKUP' not in w and not ('sting HIT' in w) for tt, w in marks)
    if q < .3: lost += 1; line += '  NOT FOUND'
    elif i + 1 < len(out) and not cut and out[i + 1][5] >= .45:
        e = (out[i + 1][4] - k) / R - d; errs.append(e * 1000); line += f'  next off by {e * 1000:+6.1f} ms'
        b = int(d * R); n = min(len(x) - b, int(.8 * R), len(out[i + 1][6])); k2 = out[i + 1][4]; z = np.zeros(n + 4000); z[:n] = x[b:b + n]
        sh = k2 - (k + b)
        if n > 4000 and k + b + n < len(rec) and abs(sh) < n // 2:
            tail = x[b:b + n]; head = np.zeros(n); h = out[i + 1][6]
            if sh >= 0: head[sh:] = h[:n - sh]
            else: head[:] = h[-sh:n - sh]
            g = np.linalg.lstsq(np.c_[tail, head], rec[k + b:k + b + n], rcond=None)[0]; bg = float(np.dot(x[:b], rec[k:k + b][:b]) / (x[:b] ** 2).sum())
            if np.sqrt((tail ** 2).mean()) > .01: tails.append(g[0] / bg); line += f'  tail {g[0] / bg:5.2f}'
    elif cut: line += '  (then cut, as meant)'
    print(line)
for m in marks: print(f'   {m[0]:7.2f} {m[1]}')
e = np.array(errs or [0]); print(f'HEARPACK parts {len(out)}, not found {lost}; joins measured {len(errs)}: middle {np.median(e):+.1f} ms, worst {e[np.argmax(abs(e))]:+.1f} ms, over 20 ms: {int((abs(e) > 20).sum())}; tails measured {len(tails)}, kept {np.median(tails or [0]):.2f} of their level (lowest {min(tails or [0]):.2f}); peak {abs(a).max():.2f}, clipped samples {int((abs(a) > .999).sum())}')

"""shot.py IN.txt OUT.png: the last whole frame of a canvas's commands as a picture, for looking at.
Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.  A test aid only: not part of the API."""
import sys
from PIL import Image, ImageDraw, ImageFont
raw = open(sys.argv[1], encoding='utf-8', errors='replace').read()
cmds = [c for c in raw.split('|')[1:] if c]
boxes = [(float(c.split()[3]), float(c.split()[4])) for c in cmds if c.startswith('F 0 0 ')]
W, H = max(boxes, key=lambda b: b[0] * b[1])
start = max(i for i, c in enumerate(cmds) if c.startswith('F ') and tuple(map(float, c.split()[3:5])) == (W, H) and c.split()[1:3] == ['0', '0'])
K = 2
img = Image.new('RGB', (int(W*K), int(H*K)), 'white'); d = ImageDraw.Draw(img)
col = '#000000'; size = 12; align = 'LEFT'
for c in cmds[:start+1]:
    if c.startswith('C '): col = c.split()[1]
for c in cmds[start:]:
    op, _, rest = c.partition(' ')
    n = rest.split()
    if op == 'C': col = n[0]
    elif op == 'S': size = float(n[0])
    elif op == 'G': align = n[0]
    elif op in 'FE':
        x, y, w, h = [float(v)*K for v in n[:4]]
        (d.rectangle if op == 'F' else d.ellipse)([x, y, x+w-1, y+h-1], fill=col)
    elif op == 'T':
        x, y, t = rest.split(' ', 2)
        f = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', int(size*K*0.9))
        d.text((float(x)*K, float(y)*K), t, font=f, fill=col, anchor={'LEFT': 'la', 'CENTER': 'ma', 'RIGHT': 'ra'}[align])
img.save(sys.argv[2])

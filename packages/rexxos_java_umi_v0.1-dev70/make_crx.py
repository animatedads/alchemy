# dev48: generate proof47/proof48 Crx.class from text, so the CRXARG02 /
# CRXSLOT1 waves run in the source-only Autobuild submission instead of
# skipping for absent binary classfiles. Same methods as proof47/Crx.java
# (multiply/join/identity/len); class bytes need not match javac's.
# Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
src = open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
S = 'Ljava/lang/String;'
methods = [
 ('multiply', '(JJ)J', lambda m, f, c, s: B(0x1e, 0x20, 0x69, 0xad), 4, 4),
 ('join', f'({S}{S}){S}',
  lambda m, f, c, s: B(0x2a, 0x2b) + ref(0xb6, m('java/lang/String', 'concat', f'({S}){S}')) + B(0xb0), 2, 2),
 ('identity', f'({S}){S}', lambda m, f, c, s: B(0x2a, 0xb0), 1, 1),
 ('len', f'({S})J',
  lambda m, f, c, s: B(0x2a) + ref(0xb6, m('java/lang/String', 'length', '()I')) + B(0x85, 0xad), 2, 1),
]
data = build('Crx', [], methods)
import os, pathlib
for d in ('proof47/classes', 'proof48/classes'):
    pathlib.Path(d).mkdir(parents=True, exist_ok=True)
    pathlib.Path(d, 'Crx.class').write_bytes(data)
print(len(data))

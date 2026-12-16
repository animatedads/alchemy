"""Remove OS feature claims from exact source-configured CPython headers.
This is an intermediate native ABI port profile, not evidence of an OS-free link.
"""
from pathlib import Path
import re,sys
src,deny,dst=map(Path,sys.argv[1:])
names=set(' '.join(x.split('#',1)[0] for x in deny.read_text().splitlines()).split())
assert all(re.fullmatch(r'(?:HAVE_[A-Z0-9_]+|PY_HAVE_PERF_TRAMPOLINE)',x) for x in names)
removed=[]
def replace(m):
    n=m[1]
    if n not in names:return m[0]
    removed.append(n)
    return f'/* #undef {n} -- RexxOS native port */'
s=re.sub(r'^#define (HAVE_[A-Z0-9_]+|PY_HAVE_PERF_TRAMPOLINE)\s+1$',replace,src.read_text(),flags=re.M)
dst.write_text(s)
print(f'{len(removed)} detected host features disabled in native candidate')
print('\n'.join(sorted(removed)))

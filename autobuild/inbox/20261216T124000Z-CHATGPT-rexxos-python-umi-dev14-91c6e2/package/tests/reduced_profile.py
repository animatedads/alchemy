"""Generate experimental reduced CPython builtin table from pinned distro config."""
import re,sys,pathlib
remove=set('_sha2 _socket select _posixsubprocess fcntl grp syslog pwd _elementtree pyexpat zlib'.split())
s=pathlib.Path(sys.argv[1]).read_text(); seen=set()
def filt(m):
    name=m.group(1)
    if name in remove: seen.add(name); return ''
    return m.group(0)
s=re.sub(r'^\s*\{"([^"]+)",\s*\w+\},[^\n]*$',filt,s,flags=re.M)
if seen!=remove: raise SystemExit(f'config mismatch: missing {remove-seen}')
pathlib.Path(sys.argv[2]).write_text(s)

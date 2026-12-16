"""Build an explicit frozen resource inventory from the matching genuine CPython stdlib."""
import sys, pathlib, marshal, hashlib, importlib.util
if sys.version_info[:3] != (3,13,5):
    raise SystemExit('expected CPython 3.13.5; do not mix marshal versions')
root=pathlib.Path(sys.argv[1]); out=pathlib.Path(sys.argv[2]); manifest=pathlib.Path(sys.argv[3]); overlay=pathlib.Path(sys.argv[4]) if len(sys.argv)>4 else None
modules='''__future__ encodings encodings.aliases encodings.utf_8 encodings.ascii encodings.latin_1 encodings.utf_16 encodings.utf_16_le encodings.utf_16_be encodings.cp1252 collections _collections_abc contextlib copy copyreg enum functools keyword linecache operator re re._casefix re._compiler re._constants re._parser reprlib struct textwrap traceback types warnings weakref _weakrefset _colorize token tokenize json json.decoder json.encoder json.scanner xml xml.etree xml.etree.ElementPath xml.etree.ElementTree xml.parsers xml.parsers.expat'''.split()
rows=[]; entries=[]; lines=['/* Generated frozen CPython resources; build-time only. */']
for i,name in enumerate(modules):
    p=root.joinpath(*name.split('.')); package=p.is_dir(); p=p/'__init__.py' if package else p.with_suffix('.py')
    rel=p.relative_to(root); source=overlay/rel if overlay and (overlay/rel).is_file() else p
    raw=source.read_bytes(); code=compile(raw,'<umi-rom/'+str(rel)+'>','exec',dont_inherit=True,optimize=0); blob=marshal.dumps(code)
    lines.append('static const unsigned char frozen_%d[]={%s};'%(i,','.join(map(str,blob))))
    entries.append('{"%s",frozen_%d,%d,%d},'%(name,i,len(blob),package))
    rows.append(f'{name}\t{int(package)}\t{len(blob)}\t{hashlib.sha256(raw).hexdigest()}\t{hashlib.sha256(blob).hexdigest()}')
lines+=['static const struct _frozen umi_frozen[]={',*entries,'{0,0,0,0}};']
out.write_text('\n'.join(lines)+'\n'); manifest.write_text('module\tpackage\tbytes\tsource_sha256\tmarshal_sha256\n'+'\n'.join(rows)+'\n')
print(f'{len(rows)} frozen resources; {sum(int(r.split(chr(9))[2]) for r in rows)} bytes')

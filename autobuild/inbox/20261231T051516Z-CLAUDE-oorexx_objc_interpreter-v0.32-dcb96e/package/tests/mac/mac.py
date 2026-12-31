#!/usr/bin/env python3
# mac.py FILE.m [mrc]: what clang writes for a Mac about each class, method, property, ivar and @encode of the file,
# beside what the interpreter tells about them. -k keeps the program with its main (FILE.run.m). Needs clang; OCHOME is the package.
import re,subprocess,sys,os,tempfile
here=os.path.dirname(os.path.abspath(__file__)); f=sys.argv[1]; arc='-fno-objc-arc' if 'mrc' in sys.argv else '-fobjc-arc'
src=open(f).read()
r=subprocess.run(['clang','-target','arm64-apple-macosx13',arc,'-fblocks','-w','-I',here+'/hdr','-S','-emit-llvm',f,'-o','-'],capture_output=True,text=True)
if r.returncode: print(r.stderr[:1500]); sys.exit(2)
G={}
for l in r.stdout.splitlines():
    m=re.match(r'@("[^"]*"|[\w.$]+) = (.*)$',l)
    if m: G[m.group(1).strip('"')]=m.group(2)
def text(n):
    m=re.search(r' c"(.*)\\00"',G[n]); 
    if not m: return ''
    return re.sub(r'\\([0-9A-F]{2})',lambda x:chr(int(x.group(1),16)),m.group(1))
def refs(n):
    body=G[n].split(' global ',1)[-1].split(' constant ',1)[-1].split(', section')[0]
    return [x.strip('"') for x in re.findall(r'@("[^"]*"|[\w.$]+)',body)]
want=[]
for sign,k in (('-','INSTANCE'),('+','CLASS')):
    for n in G:
        m=re.match(r'_OBJC_\$_%s_METHODS_(\w+)$'%k,n)
        if m:
            q=refs(n)
            for i in range(0,len(q)-2,3): want.append('%s %s %s %s'%(m.group(1),sign,text(q[i]),text(q[i+1])))
for n in G:
    m=re.match(r'_OBJC_\$_PROP_LIST_(\w+)$',n)
    if m and ('OBJC_CLASS_$_'+m.group(1)) in G:
        q=refs(n)
        for i in range(0,len(q)-1,2): want.append('%s P %s %s'%(m.group(1),text(q[i]),text(q[i+1])))
    m=re.match(r'_OBJC_\$_INSTANCE_VARIABLES_(\w+)$',n)
    if m:
        q=refs(n)
        for i in range(0,len(q)-2,3): want.append('%s V %s %s %s'%(m.group(1),text(q[i+1]),text(q[i+2]),re.search(r'(?:global|constant) i\d+ (\d+)',G[q[i]]).group(1)))
enc=re.findall(r'\*(e\d+) *= *@encode',src)
for e in enc: want.append('E %s %s'%(e,text(refs(e)[0])))
classes=re.findall(r'@implementation (\w+)(?!\s*\()',src); classes=list(dict.fromkeys(classes))
main='#import <stdio.h>\n#import <objc/runtime.h>\n'+src+'''
static void tell(Class c, const char *n) { unsigned k; unsigned i; Method *m;
 m = class_copyMethodList(c, &k); for (i = 0; i < k; i++) printf("%s - %s %s\\n", n, sel_getName(method_getName(m[i])), method_getTypeEncoding(m[i]));
 m = class_copyMethodList(object_getClass(c), &k); for (i = 0; i < k; i++) printf("%s + %s %s\\n", n, sel_getName(method_getName(m[i])), method_getTypeEncoding(m[i]));
 objc_property_t *p = class_copyPropertyList(c, &k); for (i = 0; i < k; i++) printf("%s P %s %s\\n", n, property_getName(p[i]), property_getAttributes(p[i]));
 Ivar *v = class_copyIvarList(c, &k); for (i = 0; i < k; i++) printf("%s V %s %s %ld\\n", n, ivar_getName(v[i]), ivar_getTypeEncoding(v[i]), (long)ivar_getOffset(v[i])); }
int main(void) {
'''+''.join('tell([%s class], "%s");\n'%(c,c) for c in classes)+''.join('printf("E %s %%s\\n", %s);\n'%(e,e) for e in enc)+'return 0; }\n'
t=(f[:-2]+".run.m" if "-k" in sys.argv else tempfile.mktemp(".m")); open(t,'w').write(main)
o=subprocess.run(['rexx',os.environ['OCHOME']+'/bin/objc.rex',t]+(['mrc'] if arc!='-fobjc-arc' else []),capture_output=True,text=True)
got=o.stdout.splitlines()
if '-v' in sys.argv or o.returncode or len(got)<3: print(o.stderr[-600:],t)
if len(got)<3: sys.exit(1)
names=set(classes); bad=0
for x in sorted(set(want)-set(got)): 
    if x.split()[0] in names|{'E'}: print('MAC ',x); bad+=1
for x in sorted(set(got)-set(want)): print('MINE',x); bad+=1
# order of properties and ivars
for c in classes:
  for k in 'PV':
    a=[x for x in want if x.startswith(c+' '+k)]; b=[x for x in got if x.startswith(c+' '+k)]
    if a!=b and sorted(a)==sorted(b): print('ORDER',c,k,[x.split()[2] for x in a],[x.split()[2] for x in b]); bad+=1
print(f, len(want),'facts,', bad,'differences')

#!/usr/bin/env python3
# gen_mac.py SEED: a program of random types, protocols and classes, for mac.py
import random,sys
R=random.Random(int(sys.argv[1])); out=['#import <Foundation/Foundation.h>']
P=R.random; C=R.choice
base=['char','signed char','unsigned char','short','unsigned short','int','unsigned int','long','unsigned long','long long','unsigned long long','float','double','long double','BOOL','NSInteger','NSUInteger','CGFloat','NSRange','CGPoint','CGRect','NSComparisonResult','unsigned','__int128']
objs=['id','NSString *','NSNumber *','NSArray *','NSMutableArray<NSString *> *','NSDictionary<NSString *, id> *','id<NSCopying>','NSMutableString *','NSError *','NSObject<NSCopying> *','NSDate *']
tds=[]; structs=[]; enums=[]; protos=[]; classes=[]; n=0
def new(p):
    global n; n+=1; return p+str(n)
def scalar():
    k=P()
    if k<.55: return C(base)
    if k<.7 and structs: return C(structs)
    if k<.8 and enums: return C(enums)
    if k<.95 and tds: return C(tds)[0]
    return C(base)
def isobj(t): return t.endswith('*') and t[:2]=='NS' or t.startswith('id') or t in objn
objn=set()
def decl(name,where):
    "a declaration of a non-object; where: field param ivar prop"
    k=P(); c=C(['','','const ']) if where!='x' else ''
    t=scalar()
    if t in objn: t='int'
    if k<.42: return (c if where!='prop' else '')+t+' '+name
    if k<.62: return c+t+' '+C(['*','*','**','*const '] if where not in('prop',) else ['*','*','**'])+name
    if k<.72 and where in('field','ivar'): return t+' '+name+'[%d]'%R.randint(1,5)+(C(['','[2]']))
    if k<.77: return C(['int','void','char *','const char *'])+' (*'+name+')('+C(['int','void','char *, double'])+')'
    if k<.82: return c+C(['void','char'])+' *'+name
    if k<.86 and where in('field','ivar'): return t2()+' '+name+':'+str(R.randint(1,7))
    if k<.90: return 'SEL '+name
    if k<.93: return c+t+' (*'+name+')[%d]'%R.randint(1,4) if where!='prop' else 'Class '+name
    return 'struct Unseen *'+name
def t2(): return C(['int','unsigned','unsigned char','short','unsigned long long','BOOL']) if 0 else C(['int','unsigned int','unsigned char','short','unsigned long long'])
def ptype():
    if P()<.35: o=C(objs+sorted(objn)); return C(['','','const '])*(o=='id')+o
    if P()<.12: return 'void (^)(%s)'%C(['void','int','id, BOOL *'])
    s=decl('@@','param')
    if P()<.12: s=C(['const ',''])+C(base[:12])+' @@'+C(['[]','[3]','[2][2]'])
    s=s.replace('@@','').strip()
    if P()<.1: s=C(['in ','out ','inout ','bycopy ','byref '])+s
    return s
for i in range(R.randint(2,7)):
    k=P()
    if k<.4:
        nm=new('S'); u=C(['struct','struct','struct','union']); fs=[]
        for j in range(R.randint(1,5)): fs.append(decl('f%d'%j,'field')+';')
        if P()<.3: fs.append('struct %s *link;'%nm if u=='struct' else 'int zz;')
        if P()<.25: fs.append('struct { int in1; %s; };'%decl('in2','field'))
        if P()<.5: out.append('%s %s { %s };'%(u,nm,' '.join(fs))); structs.append(u+' '+nm)
        else: out.append('typedef %s %s{ %s } T%s;'%(u,C([nm+' ',''])if 'link' not in ' '.join(fs) else nm+' ',' '.join(fs),nm)); structs.append('T'+nm)
    elif k<.6:
        nm=new('E'); neg=C(['',' = -1']); fx=C(['',' : short',' : NSUInteger',' : unsigned char']); neg='' if fx else neg
        if P()<.5: out.append('enum %s%s { %sa%s, %sb };'%(nm,fx,nm,neg,nm)); enums.append('enum '+nm)
        else: out.append('typedef enum%s { %sa%s, %sb } T%s;'%(fx,nm,neg,nm,nm)); enums.append('T'+nm)
    elif k<.9:
        nm=new('Y'); d=decl(nm,'param'); 
        if 'Unseen' in d or ')[' in d: d='const char *'+nm
        out.append('typedef '+d+';'); tds.append((nm,))
    else:
        nm=new('O'); out.append('typedef '+C(objs)+C([' ',' '])+nm+';'); objn.add(nm)
def props(k,proto,seen):
    r=[]
    for i in range(k):
        nm=new('p'); a=[]
        if P()<.5: a.append(C(['nonatomic','atomic']))
        if P()<.25: a.append('readonly')
        if P()<.15: a.append('getter=is'+nm)
        if P()<.1 and 'readonly' not in a: a.append('setter=put%s:'%nm)
        if P()<.5:
            t=C(objs+sorted(objn)); a.append(C(['strong','copy','weak','retain','unsafe_unretained','strong']))
            r.append((nm,'@property (%s) %s %s;'%(', '.join(a),t,nm)))
        elif P()<.12: a.append('copy'); r.append((nm,'@property (%s) void (^%s)(int);'%(', '.join(a),nm)))
        else: r.append((nm,'@property%s %s;'%(' ('+', '.join(a)+')' if a else '',decl(nm,'prop'))))
    return r
def ivars(k):
    r=[]
    for i in range(k):
        nm=new('v')
        if P()<.35: r.append(C(['','','__weak ','__unsafe_unretained ','__strong '])+C(objs+sorted(objn))+' '+nm+';')
        else: r.append(decl(nm,'ivar')+';')
    return ' '.join(r)
def meth(k,body):
    r=[]
    for i in range(k):
        s=C('--+')+' ('+C(['void','oneway void','instancetype',ptype(),ptype()]).replace('[]','*').replace('[3]','*').replace('[2][2]','*')+')'
        if s.startswith('+') or 1: pass
        for j in range(R.randint(0,4)): s+=C(['',' ']).join(['']) + new('m')+':('+ptype()+')a%d '%j
        if ':' not in s: s+=new('m')
        r.append(s)
    return r
for i in range(R.randint(0,3)):
    nm=new('P'); up=['NSObject','NSCopying']+protos; ad=R.sample(up,min(len(up),R.randint(0,2)))
    ps=props(R.randint(0,3),1,0); half=R.randint(0,len(ps))
    out.append('@protocol %s%s %s %s %s @end'%(nm,' <%s>'%', '.join(ad) if ad else '',' '.join(x[1] for x in ps[:half]),'@optional' if half<len(ps) else '',' '.join(x[1] for x in ps[half:])))
    protos.append(nm)
for i in range(R.randint(1,3)):
    nm=new('C'); ad=R.sample(protos,R.randint(0,min(2,len(protos)))); p1=props(R.randint(0,5),0,0); p2=props(R.randint(0,3),0,0)
    ext=''
    if P()<.5: ext='@interface %s () %s%s @end'%(nm,'{ %s } '%ivars(R.randint(1,2)) if P()<.4 else '',' '.join(x[1] for x in p2))
    out.append('@interface %s : %s%s { %s } %s @end'%(nm,C(['NSObject']+classes),' <%s>'%', '.join(ad) if ad else '',ivars(R.randint(0,5)),' '.join(x[1] for x in p1)))
    if ext: out.append(ext); p1=p1+p2
    syn=[]
    for x in R.sample(p1,min(len(p1),R.randint(0,2))): syn.append(C(['@synthesize %s;','@synthesize %s = u_%s;','@synthesize %s = _%s;','@dynamic %s;']).replace('%s',x[0]))
    out.append('@implementation %s%s %s\n%s @end'%(nm,' { %s }'%ivars(R.randint(1,3)) if P()<.3 else '',' '.join(syn),'\n'.join(m+' { %s; }'%('return (__typeof__(%s))0'%0 if 0 else 'extern void stop(void) __attribute__((noreturn)); stop()') for m in meth(R.randint(0,5),1))))
    classes.append(nm)
en=[]
for i in range(R.randint(4,14)):
    t=ptype()
    while t.split()[0] in('in','out','inout','bycopy','byref') or t.endswith('[]') : t=ptype()
    if 'id *' in t or t in objn: t='id'
    en.append('*e%d=@encode(%s)'%(i+1,t))
en.append('*e%d=@encode(%s)'%(i+2,C(classes)))
out.append('const char '+', '.join(en)+';')
print('\n'.join(out))

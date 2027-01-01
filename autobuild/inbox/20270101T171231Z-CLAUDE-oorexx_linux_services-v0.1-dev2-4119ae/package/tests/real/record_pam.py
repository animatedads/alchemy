# record_pam.py -- random PAM stacks (jumps, substack, include, all controls) through the real libpam; writes pam_stacks.txt.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 January 2027. Root in a throw-away Ubuntu 24.04 with pamtester; pam_debug.so gives
# each line its answer. Python because this part runs on the real machine.
import random,subprocess,os
random.seed(20270101); D='/etc/pam.d/'; C=['success','auth_err','user_unknown','ignore','authinfo_unavail','perm_denied']
def control():
    k=random.random()
    if k<.55: return random.choice(['required','requisite','sufficient','optional'])
    a=['ok','done','bad','die','ignore','reset','1','1','2','3']
    return '[success=%s default=%s%s]'%(random.choice(a),random.choice(a),random.choice(['',' ignore='+random.choice(a),' user_unknown='+random.choice(a)]))
def lines(n,subs):
    out=[]
    for i in range(n):
        if subs and random.random()<.3: out.append('auth %s %s'%(random.choice(['substack','substack','include']),random.choice(subs)))
        else: out.append('auth %s pam_debug.so auth=%s'%(control(),random.choice(C)))
    return out
ver=subprocess.run("dpkg-query -W -f '${Version}' libpam0g",shell=True,capture_output=True,text=True).stdout
o=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'pam_stacks.txt'),'w'); o.write('# random stacks and what libpam %s of Ubuntu 24.04 answered; written by record_pam.py. Do not edit.\n'%ver)
T={'Authentication failure':'auth_err','Permission denied':'perm_denied','User not known to the underlying authentication module':'user_unknown','Authentication service cannot retrieve authentication info':'authinfo_unavail','The return value should be ignored by PAM dispatch':'ignore'}
for n in range(400):
    f={'zz-c':lines(random.randint(1,3),[]),'zz-b':lines(random.randint(1,4),['zz-c']),'zz-a':lines(random.randint(1,5),['zz-b','zz-c'])}
    for k,v in f.items(): open(D+k,'w').write('\n'.join(v)+'\n')
    r=subprocess.run(['pamtester','zz-a','root','authenticate'],capture_output=True,text=True,stdin=subprocess.DEVNULL)
    a='success' if r.returncode==0 else T.get(r.stderr.strip().replace('pamtester: ',''),r.stderr.strip())
    o.write('=== %s\n'%a+''.join('%s\n'%(k+': '+x) for k,v in f.items() for x in v))
for k in ('zz-a','zz-b','zz-c'): os.remove(D+k)
o.close()

# lines2small.py FOLDER FILE.. : each line "statements ||| before main" of a batch as a small case with g++'s answer
import sys,subprocess,os
out=sys.argv[1]; prelude=open('/dev/null').read()
for f in sys.argv[2:]:
    tag=os.path.basename(f).split('.')[0]
    for i,l in enumerate(open(f).read().split('\n')):
        if not l.strip() or l.startswith('#'): continue
        l=l.replace('@@','\n')
        body,_,pre=l.partition('|||'); text=(pre+'\n' if pre else '')+'int main(){ '+body.strip()+' return 0; }\n'
        open('/tmp/l.cpp','w').write('#include <bits/stdc++.h>\n'+text)
        r=subprocess.run(['g++','-std=c++20','-w','-fsanitize=address,undefined','-fno-sanitize-recover=all','-o','/tmp/l','/tmp/l.cpp'],capture_output=True)
        if r.returncode: print('NOCOMPILE',tag,i+1); continue
        r=subprocess.run(['/tmp/l'],capture_output=True,env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0'})
        if r.returncode or b'\0' in r.stdout: print('LEFT OUT',tag,i+1,r.returncode); continue
        n='%s/%s_%02d'%(out,tag,i+1); open(n+'.cpp','w').write(text); open(n+'.exp','wb').write(r.stdout)

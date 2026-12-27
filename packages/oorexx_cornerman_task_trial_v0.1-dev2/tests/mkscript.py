"""the stand-in's script for the rehearsal: a weak plan, a better one after the person's no, a wrong program, one that the bench cannot run, a sound one"""
import json,os,sys
h=os.path.dirname(os.path.abspath(__file__)); prog=lambda n:open(h+'/'+n).read()
def plan(title,tests): return json.dumps({'title':title,'scope':'one program that adds up money','steps':[{'id':'S1','text':'Write the program.','engine':'cpp','attempts':4,'tests':tests}]})
good={'input':'b 1.50\na 2\nb 0.25\n','expect':'a 2.00\nb 1.75\ntotal 3.75','exit':0}
tests=[good,{'input':'rent -0.75\n','expect':'rent -0.75\ntotal -0.75','exit':0},{'input':'a 1\n\nA 2\n','expect':'bad line 3','exit':2}]
sub=lambda p:['.*submit',{'task':'K1','step':'S1','attempt':'@A','fence':'@F','program':p}]; claim=['.*claim',{'task':'K1','step':'S1'}]
json.dump([['.*propose',{'plan':plan('Weak plan',[good])}],None,['.*propose',{'plan':plan('Better plan',tests),'task':'K1'}],None,
 claim,sub(prog('wrong_sign.cpp')),claim,sub('#include <no_such_header_here>\nint main() { return 0; }\n'),sub(prog('reference_vector.cpp')),None],open(sys.argv[1],'w'))

if len(sys.argv)>2 and sys.argv[2]=='rpg':
    held=json.load(open(h+'/../parts/held-back-rpg.json'))['steps'][0]['tests']
    rpg=json.dumps({'title':'Price a line','scope':'one program that others call','steps':[{'id':'S1','text':'Write ORDERPRC.','engine':'asm-ibm-rpgle','attempts':4,'tests':[held[0],held[5]]}]})
    json.dump([['.*propose',{'plan':rpg}],None,claim,sub(prog('wrong_limit.rpgle')),claim,sub(prog('reference_rate.rpgle')),None],open(sys.argv[1],'w'))

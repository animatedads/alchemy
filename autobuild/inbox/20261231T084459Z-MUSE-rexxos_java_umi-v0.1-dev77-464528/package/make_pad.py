import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
def torexx(m,f,c,s,text):
    return B(0x12,s(text))+ref(0xb8,m('netrexx/lang/Rexx','toRexx','(Ljava/lang/String;)Lnetrexx/lang/Rexx;'))
def say(m,f,c,s):
    return ref(0xb8,m('netrexx/lang/RexxIO','Say','(Lnetrexx/lang/Rexx;)Z'))+B(0x57)
def main(m,f,c,s):
    code=b''
    # Say("0.05".format(1,6))
    code+=torexx(m,f,c,s,'0.05')+torexx(m,f,c,s,'1')+torexx(m,f,c,s,'6')
    code+=ref(0xb6,m('netrexx/lang/Rexx','format','(Lnetrexx/lang/Rexx;Lnetrexx/lang/Rexx;)Lnetrexx/lang/Rexx;'))+say(m,f,c,s)
    # Say("0.05".right(8,'0'))
    code+=torexx(m,f,c,s,'0.05')+torexx(m,f,c,s,'8')+torexx(m,f,c,s,'0')
    code+=ref(0xb6,m('netrexx/lang/Rexx','right','(Lnetrexx/lang/Rexx;Lnetrexx/lang/Rexx;)Lnetrexx/lang/Rexx;'))+say(m,f,c,s)
    # Say("abc".substr(1,8))
    code+=torexx(m,f,c,s,'abc')+torexx(m,f,c,s,'1')+torexx(m,f,c,s,'8')
    code+=ref(0xb6,m('netrexx/lang/Rexx','substr','(Lnetrexx/lang/Rexx;Lnetrexx/lang/Rexx;)Lnetrexx/lang/Rexx;'))+say(m,f,c,s)
    code+=B(0x03,0xac)
    return code
cls=build('PadTest',[],[('go','()I',main,2,4)])
open('PadTest.class','wb').write(cls); print('PadTest',len(cls))

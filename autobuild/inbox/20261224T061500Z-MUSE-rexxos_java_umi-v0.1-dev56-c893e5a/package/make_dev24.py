import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
def go(m,f,c,s):
    code=b''
    # result local1
    code+=B(0x03,0x3c) # iconst_0 istore_1
    def add():
        return B(0x60,0x3c)
    def loadr(): return B(0x1b)
    # matches
    code+=loadr()+B(0x12,s('abc123'),0x12,s('[a-z]+[0-9]+'))+ref(0xb6,m('java/lang/String','matches','(Ljava/lang/String;)Z'))+add()
    # replaceAll length: a#b#c# =6
    code+=loadr()+B(0x12,s('a1b22c333'),0x12,s('[0-9]+'),0x12,s('#'))+ref(0xb6,m('java/lang/String','replaceAll','(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;'))
    code+=ref(0xb6,m('java/lang/String','length','()I'))+add()
    # split: 3 parts + part[1] length 2
    code+=loadr()+B(0x12,s('x,yy,zzz'),0x12,s(','))+ref(0xb6,m('java/lang/String','split','(Ljava/lang/String;)[Ljava/lang/String;'))+B(0x4d) # astore_2
    code+=B(0x2c,0xbe,0x60,0x3c)
    code+=loadr()+B(0x2c,0x04,0x32)+ref(0xb6,m('java/lang/String','length','()I'))+add()
    # Pattern find group lengths 3+2
    code+=loadr()+B(0x12,s('[0-9]+'))+ref(0xb8,m('java/util/regex/Pattern','compile','(Ljava/lang/String;)Ljava/util/regex/Pattern;'))
    code+=B(0x12,s('ab123cd45'))+ref(0xb6,m('java/util/regex/Pattern','matcher','(Ljava/lang/CharSequence;)Ljava/util/regex/Matcher;'))+B(0x4e) # astore_3
    code+=B(0x2d)+ref(0xb6,m('java/util/regex/Matcher','find','()Z'))+B(0x57)
    code+=loadr()+B(0x2d)+ref(0xb6,m('java/util/regex/Matcher','group','()Ljava/lang/String;'))+ref(0xb6,m('java/lang/String','length','()I'))+add()
    code+=B(0x2d)+ref(0xb6,m('java/util/regex/Matcher','find','()Z'))+B(0x57)
    code+=loadr()+B(0x2d)+ref(0xb6,m('java/util/regex/Matcher','group','()Ljava/lang/String;'))+ref(0xb6,m('java/lang/String','length','()I'))+add()
    # Stream.of strings collect joining("-") length: "aa-bb-cc"=8 ; of(Object[]) via anewarray
    code+=loadr()+B(0x06,0xbd)+struct.pack('>H',c('java/lang/String'))+B(0x59,0x03,0x12,s('aa'),0x53,0x59,0x04,0x12,s('bb'),0x53,0x59,0x05,0x12,s('cc'),0x53)
    code+=ref(0xb8,m('java/util/stream/Stream','of','([Ljava/lang/Object;)Ljava/util/stream/Stream;'))
    code+=B(0x12,s('-'))+ref(0xb8,m('java/util/stream/Collectors','joining','(Ljava/lang/CharSequence;)Ljava/util/stream/Collector;'))
    code+=ref(0xb9,m('java/util/stream/Stream','collect','(Ljava/util/stream/Collector;)Ljava/lang/Object;'))+B(0,0)
    # invokeinterface needs count bytes: fix below by using mref? guest treats b9 same; our ref() emits b9+idx only
    code+=ref(0xb6,m('java/lang/String','length','()I'))+add()
    code+=loadr()+B(0xac)
    return code
main=build('Dev24Main',[],[('go','()I',go,4,4)])
open('Dev24Main.class','wb').write(main); print('Dev24Main',len(main))

import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
def go(m,f,c,s):
    code=B(0x03,0x3c)
    def add(): return B(0x60,0x3c)
    def loadr(): return B(0x1b)
    code+=loadr()+B(0x12,s('(\\d{2,4})-(cat|dog)'))+ref(0xb8,m('java/util/regex/Pattern','compile','(Ljava/lang/String;)Ljava/util/regex/Pattern;'))
    code+=B(0x12,s('x123-cat y'))+ref(0xb6,m('java/util/regex/Pattern','matcher','(Ljava/lang/CharSequence;)Ljava/util/regex/Matcher;'))+B(0x4d)
    code+=B(0x2c)+ref(0xb6,m('java/util/regex/Matcher','find','()Z'))+B(0x57)
    for gi in (1,2):
        code+=loadr()+B(0x2c,0x03+gi)+ref(0xb6,m('java/util/regex/Matcher','group','(I)Ljava/lang/String;'))+ref(0xb6,m('java/lang/String','length','()I'))+add()
    code+=loadr()+B(0x2c)+ref(0xb6,m('java/util/regex/Matcher','groupCount','()I'))+add()
    code+=loadr()+B(0x12,s('aaa'),0x12,s('a{3}'))+ref(0xb6,m('java/lang/String','matches','(Ljava/lang/String;)Z'))+add()
    code+=loadr()+B(0x12,s('dog'),0x12,s('cat|dog'))+ref(0xb6,m('java/lang/String','matches','(Ljava/lang/String;)Z'))+add()
    # IntStream.range(0,10).boxed().collect(toList()).size() =10
    code+=loadr()+B(0x03,0x10,10)+ref(0xb8,m('java/util/stream/IntStream','range','(II)Ljava/util/stream/IntStream;'))
    code+=ref(0xb9,m('java/util/stream/IntStream','boxed','()Ljava/util/stream/Stream;'))+B(1,0)
    code+=ref(0xb8,m('java/util/stream/Collectors','toList','()Ljava/util/stream/Collector;'))
    code+=ref(0xb9,m('java/util/stream/Stream','collect','(Ljava/util/stream/Collector;)Ljava/lang/Object;'))+B(2,0)
    code+=ref(0xb9,m('java/util/List','size','()I'))+B(1,0)+add()
    code+=loadr()+B(0xac)
    return code
main=build('Dev25Main',[],[('go','()I',go,4,3)])
open('Dev25Main.class','wb').write(main); print(len(main))

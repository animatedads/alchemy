import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
LD='java/time/LocalDate'; LDT='java/time/LocalDateTime'; DTF='java/time/format/DateTimeFormatter'
DU='java/time/Duration'; IN='java/time/Instant'
def go(m,f,c,s):
    code=B(0x03,0x3c)
    def add(): return B(0x60,0x3c)
    def loadr(): return B(0x1b)
    def ldc(v): return B(0x13)+struct.pack('>H',s(v))
    code+=B(0x11)+struct.pack('>h',2026)+B(0x10,12,0x10,16)+ref(0xb8,m(LD,'of','(III)L'+LD+';'))+B(0x4d)
    code+=B(0x2c,0x10,16)+ref(0xb6,m(LD,'plusDays','(J)L'+LD+';'))+B(0x4e) # astore_3? 0x4e yes
    code+=loadr()+B(0x2d)+ref(0xb6,m(LD,'getYear','()I'))+B(0x11)+struct.pack('>h',2020)+B(0x64)+add() # 7
    code+=loadr()+B(0x2d)+ref(0xb6,m(LD,'getMonthValue','()I'))+add()
    code+=loadr()+B(0x2d)+ref(0xb6,m(LD,'getDayOfMonth','()I'))+add()
    code+=loadr()+B(0x2c)+ref(0xb6,m(LD,'getDayOfWeek','()Ljava/time/DayOfWeek;'))
    code+=ref(0xb6,m('java/time/DayOfWeek','getValue','()I'))+add() # Wed=3
    code+=loadr()+B(0x2c)+ldc('yyyy-MM-dd')+ref(0xb8,m(DTF,'ofPattern','(Ljava/lang/String;)L'+DTF+';'))
    code+=ref(0xb6,m(LD,'format','(L'+DTF+';)Ljava/lang/String;'))
    code+=ref(0xb6,m('java/lang/String','length','()I'))+add()
    code+=loadr()+ldc('2026-12-16')+ref(0xb8,m(LD,'parse','(Ljava/lang/String;)L'+LD+';'))
    code+=B(0x2c)+ref(0xb6,m(LD,'isEqual','(Ljava/time/chrono/ChronoLocalDate;)Z'))+add()
    code+=loadr()+B(0x2c,0x2d)+ref(0xb8,m(DU,'between','(Ljava/time/temporal/Temporal;Ljava/time/temporal/Temporal;)L'+DU+';'))
    code+=ref(0xb6,m(DU,'toDays','()J'))+B(0x88)+add()
    code+=loadr()+B(0x14)+struct.pack('>H',0)+B(0x00) # placeholder replaced below
    code=code[:-4]
    code+=B(0x09)+ref(0xb8,m(IN,'ofEpochMilli','(J)L'+IN+';'))
    code+=ref(0xb6,m(IN,'toEpochMilli','()J'))+B(0x88)+B(0x04,0x60)+add()
    code+=loadr()+B(0xac)
    return code
main=build('Dev30Main',[],[('go','()I',go,5,4)])
open('Dev30Main.class','wb').write(main); print(len(main),7+1+1+3+10+1+16+1)

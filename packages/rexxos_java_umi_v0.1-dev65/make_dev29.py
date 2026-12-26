import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
RS='javax/microedition/rms/RecordStore'; RE='javax/microedition/rms/RecordEnumeration'
CN='javax/microedition/io/Connector'; SC='javax/microedition/io/StreamConnection'
def go(m,f,c,s):
    code=B(0x03,0x3c)
    def add(): return B(0x60,0x3c)
    def loadr(): return B(0x1b)
    code+=B(0x13)+struct.pack('>H',s('test'))+B(0x04)+ref(0xb8,m(RS,'openRecordStore','(Ljava/lang/String;Z)L'+RS+';'))+B(0x4d)
    code+=B(0x2c,0x13)+struct.pack('>H',s('hello'))+ref(0xb6,m('java/lang/String','getBytes','()[B'))+B(0x03,0x08)
    code+=ref(0xb6,m(RS,'addRecord','([BII)I'))+B(0x3e)  # id local3
    code+=loadr()+B(0x1d)+add()
    code+=loadr()+B(0x2c,0x1d)+ref(0xb6,m(RS,'getRecord','(I)[B'))+B(0xbe)+add()
    code+=loadr()+B(0x2c)+ref(0xb6,m(RS,'getNumRecords','()I'))+add()
    code+=B(0x2c,0x01,0x01,0x03)+ref(0xb6,m(RS,'enumerateRecords','(Ljavax/microedition/rms/RecordFilter;Ljavax/microedition/rms/RecordComparator;Z)L'+RE+';'))+B(0x4e)
    code+=loadr()+B(0x2d)+ref(0xb9,m(RE,'nextRecordId','()I'))+B(0x00,0x00)+add()
    # Connector
    code+=B(0x13)+struct.pack('>H',s('slot:test'))+ref(0xb8,m(CN,'open','(Ljava/lang/String;)Ljavax/microedition/io/Connection;'))+B(0x3a,0x04)
    code+=B(0x19,0x04)+ref(0xb9,m(SC,'openDataOutputStream','()Ljava/io/DataOutputStream;'))+B(0x00,0x00)+B(0x4d)
    code+=B(0x2c,0x10,42)+ref(0xb6,m('java/io/DataOutputStream','writeInt','(I)V'))
    code+=B(0x13)+struct.pack('>H',s('slot:test'))+ref(0xb8,m(CN,'open','(Ljava/lang/String;)Ljavax/microedition/io/Connection;'))+B(0x4d)
    code+=B(0x2c)+ref(0xb9,m(SC,'openDataInputStream','()Ljava/io/DataInputStream;'))+B(0x00,0x00)+B(0x4d)
    code+=loadr()+B(0x2c)+ref(0xb6,m('java/io/DataInputStream','readInt','()I'))+add()
    code+=loadr()+B(0xac)
    return code
main=build('Dev29Main',[],[('go','()I',go,5,6)])
open('Dev29Main.class','wb').write(main); print(len(main),1+5+1+1+42)

import struct
m=open('/home/claude/plex/pg.bin','rb').read(); w=lambda a:struct.unpack('>I',m[a:a+4])[0]
def dump(n,a,l):
    print(n,hex(a)); 
    for i in range(0,l,32): print('  %05x +%03x'%(a+i,i),m[a+i:a+i+32].hex(' ',4))
e='AOSVSAM '.encode('cp037'); q=m.find(e); last=0
while q>=0:
    b=q-4
    if m[b:b+4].hex()=='47ff000c' and w(b+32)>0x1000 and w(b+32)<0xf00000:
        acb=w(b+32); print('slot',hex(b),'ACB',hex(acb),'ASCB',hex(w(b+36)),'AMBL',hex(w(b+40)),'file',hex(w(b+44)),'work',hex(w(b+48)),'gen',w(b+52), 'acb ambl now',hex(w(acb+4)),'inrtn',hex(w(acb+8)))
        last=b
    q=m.find(e,q+1)
if last:
    ambl=w(last+40); amb=w(ambl+52)&0xffffff; dump('AMBL',ambl,64); dump('AMB',amb,64); h=w(amb+8)&0xffffff; dump('BUFC hdr',h,0x260)
dump('elements',w(h+12)&0xffffff,0x100); dump('next',w(h+4)&0xffffff,0x60)
amb=w(ambl+56)&0xffffff; h=w(amb+8)&0xffffff; dump('index hdr',h,0x20); dump('index elements',w(h+12)&0xffffff,0x60)

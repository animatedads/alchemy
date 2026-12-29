#!/usr/bin/env python3
"""make_soc.py CHIP HEADER... - registers, bits and vectors of an AVR out of the device headers of avr-libc (made from Microchip's
device files), as the lines of a .soc file.  The parts and pins are added by hand from the data sheet.
Architecture: Tom Dyer.  Code: Claude (Opus 5.6)."""
import re,sys
reg={};order=[];vec={};cur=None;consts={}
for f in sys.argv[2:]:
    for l in open(f):
        m=re.match(r'#\s*define\s+(\w+)\s+(.*?)\s*(/\*.*)?$',l)
        if not m: continue
        n,v=m.group(1),m.group(2)
        r=re.match(r'_SFR_(IO|MEM)(8|16)\s*\((0[xX][0-9a-fA-F]+)\)$',v)
        if r:
            a=int(r.group(3),16)+(32 if r.group(1)=='IO' else 0)
            if r.group(2)=='8':
                if a not in reg: reg[a]=[n,{}]; order.append(a)
                cur=a
            continue
        r=re.match(r'_VECTOR\((\d+)\)',v)
        if r and n.endswith('_vect'): vec.setdefault(int(r.group(1)),n[:-5]); continue
        if re.match(r'\d+$',v) and int(v)<8 and cur is not None and not n.endswith('_num') and re.match(r'[A-Z][A-Z0-9]*$',n) and not n.startswith('_'):
            reg[cur][1].setdefault(int(v),n)
        if re.match(r'\(?0?[xX0-9a-fA-F]+\)?$',v): consts[n]=v.strip('()')
reset={'UCSR':'20','TWSR0':'F8','TWSR':'F8','TWAR':'FE','TWDR':'FF','MCUSR':'01'}
for a in sorted(reg):
    n,b=reg[a]; v='00'
    if re.match(r'UCSR\dA',n): v='20'
    elif re.match(r'UCSR\dC',n): v='06'
    elif n in reset: v=reset[n]
    print('REG %03X %-7s %s | %s'%(a,n,v,' '.join(b.get(i,'-') for i in range(7,-1,-1))))
for k in sorted(vec): print('VECTOR %d %s'%(k,vec[k]))

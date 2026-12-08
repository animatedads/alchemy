"""Independent DNS wire fixture generation; no provider or Rexx code imported.
Run against the previous dev1 fixtures using the supplied base directory.
Only the wire byte format is asserted for opaque and gated lab RR types.
"""
from pathlib import Path
from struct import pack
from ipaddress import ip_address
import sys
root=Path(__file__).resolve().parents[1]
base=Path(sys.argv[1])
z='example.test.'
def name(s):
    if s=='.': return b'\0'
    return b''.join(bytes([len(l)])+l.encode('ascii') for l in s.rstrip('.').split('.'))+b'\0'
def rr(s,t,ttl,r): return name(s.upper())+pack('!HHIH',t,1,ttl,len(r))+r
def header(i,f,q,a,n,r): return pack('!6H',i,f,q,a,n,r)
def counted(*items):return b''.join(bytes([len(x)])+x for x in items)
def opt():return b'\0'+pack('!HHBBHH',41,1232,0,0,0,0)
basezone=(base/'lab.zone').read_text().rstrip()+'\n'
basevectors=(base/'wire_vectors.tsv').read_text().rstrip()+'\n'
ns=name('ns.example.test.')
mail=name('mail.example.test.')
target=name('service.example.test.')
sha256=bytes(range(32))
literal={
1:ip_address('192.0.2.77').packed,2:ns,
3:mail,4:mail,5:target,6:ns+name('admin.example.test.')+pack('!5I',5,3600,600,86400,60),
7:mail,8:mail,9:mail,10:b'',11:ip_address('192.0.2.2').packed+b'\x06\x80',
12:target,13:counted(b'X86-64',b'REXXOS'),14:mail+ns,15:pack('!H',10)+mail,
16:counted(b'v=spf1 include:example.test -all',b'space and \x00octets'),
17:mail+ns,18:pack('!H',1)+target,19:counted(b'123456789'),
20:counted(b'12345678',b'01'),21:pack('!H',5)+target,
22:bytes.fromhex('47000580'),23:target,24:pack('!HBBIIIH',1,8,2,300,2000000000,1000000000,12345)+ns+sha256,
25:pack('!HBB',256,3,8)+sha256,26:pack('!H',20)+mail+ns,
27:counted(b'10.0',b'20.0',b'1.0'),28:ip_address('2001:db8::77').packed,
29:pack('!BBBBIII',0,0x12,0x16,0x13,2147483648,2147483648,10000000),
30:target+b'\x40',31:b'\x11\x22\x33',32:b'\x12\x34',
33:pack('!3H',10,20,5060)+target,34:b'\x01'+b'123456789',
35:pack('!2H',100,10)+counted(b'S',b'SIP+D2U',b'')+name('_sip._udp.example.test.'),
36:pack('!H',10)+target,37:pack('!HHB',1,12345,8)+sha256,
38:b'\0'+ip_address('2001:db8::1').packed,39:target,40:b'\x01\x01\x01',
42:pack('!HBB',1,24,3)+ip_address('192.0.2.0').packed[:3],
43:pack('!HBB',12345,8,2)+sha256,44:b'\x01\x02'+sha256,
45:b'\x0a\x00\x02'+sha256,
46:pack('!HBBIIIH',1,8,2,300,2000000000,1000000000,12345)+ns+sha256,
47:target+b'\x00\x01\x40',48:pack('!HBB',256,3,8)+sha256,
49:pack('!HB',1,1)+sha256,
50:b'\x01\x00\x00\x00\x00\x14'+bytes(range(20))+b'\x00\x01\x40',
51:b'\x01\x00\x00\x00\x00',52:b'\x03\x01\x01'+sha256,53:b'\x03\x01\x01'+sha256,
54:bytes.fromhex('0001'),55:bytes.fromhex('10020001')+bytes(16)+b'\x01',
56:counted(b'info'),57:pack('!HBB',256,3,8)+sha256,58:ns+target,
59:pack('!HBB',12345,8,2)+sha256,60:pack('!HBB',257,3,8)+sha256,
61:bytes.fromhex('c60304010203'),62:pack('!IH',5,3)+b'\x00\x01\x40',
63:pack('!IBB',5,1,1)+bytes(range(48)),
64:pack('!H',1)+target+pack('!HH',3,2)+pack('!H',443)+pack('!HH',4,4)+ip_address('192.0.2.7').packed,
65:pack('!H',1)+b'\0'+pack('!HH',1,3)+b'\x02h2'+pack('!HHH',3,2,443)+pack('!HH',6,16)+ip_address('2001:db8::7').packed,
66:bytes.fromhex('003b010035')+target,
99:counted(b'v=spf1 -all'),104:pack('!H',10)+bytes(8),
105:pack('!H',10)+ip_address('192.0.2.8').packed,106:pack('!H',20)+bytes(8),
107:pack('!H',10)+target,108:bytes.fromhex('001122334455'),109:bytes.fromhex('0011223344556677'),
256:pack('!HH',10,20)+b'https://example.test/service',
257:b'\x00\x05issueexample.test',
258:counted(b'vendor=example'),261:counted(b'info=example'),
32768:pack('!HBB',12345,8,2)+sha256,32769:pack('!HBB',12345,8,2)+sha256,
}
inventory=[]
for line in (root/'docs/RR_TYPE_INVENTORY.tsv').read_text().splitlines()[1:]:
    code,typ,status=line.split('\t')
    inventory.append((int(code),typ,status))
normal_records=[]; normal_vectors=[]; lab_records=[]; lab_vectors=[]
def row(label,transport,qtype,owner,answers,*,cls=1):
    q=name(owner)+pack('!HH',qtype,cls)
    rid=0x6201
    # EDNS allows large records (and 1232 is enough for these fixtures).
    query=header(rid,0x100,1,0,0,1)+q+opt()
    answer=header(rid,0x8500,1,len(answers),0,1)+q+b''.join(answers)+opt()
    return f'{label} {transport} {query.hex()} {answer.hex()}'
for code,typ,status in inventory+[(1234,'TYPE1234','OPAQUE_RDATA'),(65280,'TYPE65280','OPAQUE_RDATA'),(65534,'TYPE65534','OPAQUE_RDATA')]:
    if status=='META_OR_UNIMPLEMENTED_DELEGATION':continue
    # Apex-only NS/SOA already tested in dev1; do not synthesize child cuts.
    if code in (2,6):continue
    owner=f't{code}.{z}'
    data=literal.get(code,bytes.fromhex('00aaffc00c'))
    line=f'{owner} {typ} 120 {data.hex() or "-"}'
    v=[row(f'{typ}_{mode}',mode,code,owner,[rr(owner,code,120,data)]) for mode in ('UDP','TCP')]
    if status=='LAB_DATA_ONLY_SEMANTICS_PENDING':
        lab_records.append(line);lab_vectors+=v
    else:
        normal_records.append(line);normal_vectors+=v
# Real mail use: multiple MX values, multi-chunk DKIM, SPF and DMARC owner names.
mailowner='mailtest.'+z
mxs=[pack('!H',x)+name(f'mx{x}.{z}') for x in (10,20)]
for d in mxs:normal_records.append(f'{mailowner} MX 300 {d.hex()}')
for mode in ('UDP','TCP'):normal_vectors.append(row('ordered_mx_'+mode,mode,15,mailowner,[rr(mailowner,15,300,d) for d in mxs]))
dkim='selector1._domainkey.'+z
longtxt=counted(b'v=DKIM1; k=rsa; p='+b'A'*230,b'B'*200)
normal_records.append(f'{dkim} TXT 300 {longtxt.hex()}')
dmarc='_dmarc.'+z
dmtxt=counted(b'v=DMARC1; p=reject; rua=mailto:dmarc@example.test')
normal_records.append(f'{dmarc} TXT 300 {dmtxt.hex()}')
for owner,d,label in [(dkim,longtxt,'DKIM_split_string'),(dmarc,dmtxt,'DMARC')]:
    for mode in ('UDP','TCP'):normal_vectors.append(row(label+'_'+mode,mode,16,owner,[rr(owner,16,300,d)]))
(root/'fixtures/lab.zone').write_text(basezone+'\n'.join(normal_records)+'\n')
(root/'fixtures/wire_vectors.tsv').write_text(basevectors+'\n'.join(normal_vectors)+'\n')
(root/'fixtures/rr_data_lab.zone').write_text(basezone+'\n'.join(lab_records)+'\n')
(root/'fixtures/rr_data_vectors.tsv').write_text('\n'.join(lab_vectors)+'\n')
# Reverse authoritative zones: user-appointed IPv4 /24 and IPv6 /64.
reverse_vectors=[]
for label,addr in [('reverse4','192.0.2.77'),('reverse6','2001:db8::77')]:
    ptr=ip_address(addr).reverse_pointer+'.'
    labels=ptr.split('.')
    zone='.'.join(labels[1:] if label=='reverse4' else labels[16:])
    domain=name('host.example.test.')
    rrdata=[(zone,'SOA',300,name('ns.example.test.')+name('admin.example.test.')+pack('!5I',1,3600,600,86400,60)),(zone,'NS',300,ns),(ptr,'PTR',120,domain)]
    (root/f'fixtures/{label}.zone').write_text(zone+'\n'+'\n'.join(f'{n} {t} {ttl} {d.hex()}' for n,t,ttl,d in rrdata)+'\n')
    reverse_vectors.append(label+' '+row(label,'UDP',12,ptr,[rr(ptr,12,120,domain)]))
(root/'fixtures/reverse_vectors.tsv').write_text('\n'.join(reverse_vectors)+'\n')
print("Normal new vectors",len(normal_vectors),"gated data vectors",len(lab_vectors),"reverse",len(reverse_vectors))

#!/usr/bin/env python3
"""Render screenshots from captured real emulator output. Tom/Muse 28 Dec 2026."""
import textwrap, os
from PIL import Image, ImageDraw, ImageFont
BASE=os.path.dirname(os.path.abspath(__file__)); CAP=os.path.join(BASE,'capture')
MONO='/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf'
SANS='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'; SANSB='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
BG=(13,17,23); PANEL=(22,27,34); FG=(201,209,217); GREEN=(63,185,80); CYAN=(88,166,255); RED=(248,81,73); AMBER=(210,153,34); MUT=(139,148,158)
def font(p,s): return ImageFont.truetype(p,s)
def wrap(lines,width=118):
    out=[]
    for l in lines:
        if len(l)<=width: out.append(l)
        else: out+=textwrap.wrap(l,width=width,subsequent_indent='    ',break_long_words=False,break_on_hyphens=False) or ['']
    return out
def terminal(name,title,subtitle,sections):
    lines=[]
    for head,body in sections:
        if head: lines.append(('H',head))
        for l in body: lines.append(('L',l))
    wrapped=[]
    for kind,l in lines:
        for w in wrap([l]): wrapped.append((kind,w))
    W=1600; lh=27; H=150+lh*len(wrapped)+36
    img=Image.new('RGB',(W,H),BG); d=ImageDraw.Draw(img)
    d.rounded_rectangle([18,18,W-18,H-18],14,fill=PANEL,outline=(48,54,61),width=2)
    for i,c in enumerate([(248,81,73),(210,153,34),(63,185,80)]): d.ellipse([42+i*34,40,62+i*34,60],fill=c)
    d.text((160,36),title,font=font(SANSB,30),fill=FG)
    d.text((160,76),subtitle,font=font(SANS,20),fill=MUT)
    d.line([42,118,W-42,118],fill=(48,54,61),width=2)
    f=font(MONO,20); y=132
    for kind,l in wrapped:
        col=FG
        if kind=='H': col=CYAN
        elif l.startswith('%') or 'FAIL' in l or 'DROP' in l or 'notconnect' in l: col=RED
        elif '!!!!!' in l or 'Success rate is 100' in l or 'FORWARD' in l or 'PING OK' in l or 'HTTP 200' in l: col=GREEN
        elif '#' in l[:14] or '> ' in l[:14] or l.startswith('---'): col=AMBER
        d.text((46,y),l,font=f,fill=col); y+=lh
    img.save(os.path.join(BASE,name)); print(name,img.size)
def read(n,head=None,tail=None):
    ls=open(os.path.join(CAP,n)).read().rstrip('\n').split('\n')
    if head: ls=ls[:head]
    if tail: ls=ls[-tail:]
    return ls

terminal('02-two-switches-endpoints.png','Two switches, fibre bridge, OS/400 + MVS endpoints',
 'Real output: demo_two_switches.rex + demo_endpoints.rex  |  A~port(1) <-fibre-> B~port(22), VRYCFG *OFF/*ON',
 [('$ REXX_PATH=src rexx demo_two_switches.rex',read('demo_two_switches.txt')),
  ('$ REXX_PATH=src rexx demo_endpoints.rex  (excerpt)',read('demo_endpoints.txt')[17:41])])
terminal('03-login-link-internal.png','Friendly login, link visibility, internal state',
 'Real output: scripted cli session  |  banner, privilege 15, show link / CDP / test link / ping / internal digest',
 [('$ A~cli(array)  -- login local, tom privilege 15',read('login.txt'))])
terminal('04-fault-partition-heal.png','Fault injection: partition, then heal',
 'Real output: Bridge~injectFault("link-down") on the fibre connector, then clearFault',
 [('$ fault on the NetworkConnection element itself',read('fault.txt'))])
net=read('demo_network.txt')
terminal('05-pcap-internet.png','Pcap replay + thin network to the Internet object',
 'Real output: demo_pcap.rex + demo_network.rex  |  genuine pcap in, equipment inserted, capture out',
 [('$ REXX_PATH=src rexx demo_pcap.rex',read('demo_pcap.txt')),
  ('$ REXX_PATH=src rexx demo_network.rex  (excerpt)',net[:10]+net[10:25])])
terminal('06-nat-multi-admin.png','NAT/ACL glass-box trace + multi-admin traps',
 'Real output: Packet trace pipeline order; two VTY admins, last-writer-wins, clear line',
 [('$ packetTest 10.0.0.10 -> 203.0.113.80',read('nat.txt')),
  ('$ two admins, one running-config',read('multi.txt'))])

# Topology / workflow diagram
W,H=1800,1050; img=Image.new('RGB',(W,H),BG); d=ImageDraw.Draw(img)
d.text((60,44),'Cisco switch emulator — workflow',font=font(SANSB,44),fill=FG)
d.text((60,104),'ooRexx objects  •  deterministic state  •  faults on connection elements  •  pcap is the witness',font=font(SANS,24),fill=MUT)
boxes=[
 (60,240,300,430,'Test host /\nOS4 endpoint','DHCP · ARP · ping\nVRYCFG *OFF = port down',CYAN),
 (430,240,700,430,'Switch A','IOS CLI modes\nVLAN · ACL · STP\nlogin · show internal',GREEN),
 (770,240,1030,430,'Fibre bridge','NetworkConnection\nfaults: down/flap/loss\ncorruption · latency',RED),
 (1100,240,1360,430,'Switch B','trunk tags preserved\nCDP neighbours\nMAC learning',GREEN),
 (1430,240,1740,430,'Router / NAT\n→ Internet','DNS · DHCP · HTTP\nNAT trace · ZBFW\nunknown names refused',AMBER),
 (60,560,520,760,'Genuine pcap in','replay into a port\nfilter · recorded ticks\ndecisions journalled',CYAN),
 (660,560,1140,760,'Journal · freeze · store','every CLI line + frame\nreplay = identical digest\njump known prefixes',GREEN),
 (1280,560,1740,760,'Capture pcap out','what emerges outside\nconnections checked\ndrops named where they happen',AMBER),
]
for x1,y1,x2,y2,t,body,c in boxes:
    d.rounded_rectangle([x1,y1,x2,y2],18,fill=PANEL,outline=c,width=3)
    d.multiline_text(((x1+x2)//2,y1+24),t,font=font(SANSB,29),fill=c,anchor='ma',align='center')
    d.multiline_text(((x1+x2)//2,y1+108),body,font=font(SANS,21),fill=FG,anchor='ma',align='center')
def arrow(x1,y,x2):
    d.line([x1,y,x2,y],fill=FG,width=5); d.polygon([(x2,y),(x2-18,y-10),(x2-18,y+10)],fill=FG)
for a,b in [(300,430),(700,770),(1030,1100),(1360,1430)]: arrow(a,335,b)
def varrow(x,y1,y2):
    d.line([x,y1,x,y2],fill=FG,width=5); s=1 if y2>y1 else -1
    d.polygon([(x,y2),(x-10,y2-18*s),(x+10,y2-18*s)],fill=FG)
varrow(290,560,445); varrow(900,560,445); varrow(1510,445,560)
d.text((60,830),'A = .CiscoSwitch~new   B = .CiscoSwitch~new   Bridge = .NetworkConnector~new',font=font(MONO,26),fill=FG)
d.text((60,878),'Bridge~connect(A~port(1), B~port(22), .NetworkConnector~fibre)   A~cli   B~cli',font=font(MONO,26),fill=FG)
d.text((60,945),'Architecture: Tom Dyer · Code: Muse · v2.2 · 9,594 lines · 795 checks ALL PASS',font=font(SANS,24),fill=MUT)
img.save(os.path.join(BASE,'01-topology-workflow.png')); print('01-topology-workflow.png',img.size)

# Growth chart from README
data=[('0.1',723,32),('0.2',1037,66),('0.3',1327,93),('0.4',1908,151),('0.5',2308,204),('0.6',3949,285),('0.7',4656,343),('0.8',5809,380),('0.9',6359,436),('1.0',6708,501),('1.1',6926,554),('1.2',7537,598),('1.3',7977,649),('1.4',8333,675),('1.5',8598,695),('1.6',8795,711),('1.7',8876,724),('1.8',9138,740),('1.9',9318,757),('2.0',9467,771),('2.1',9567,783),('2.2',9594,795)]
W,H=1800,1000; img=Image.new('RGB',(W,H),BG); d=ImageDraw.Draw(img)
d.text((60,44),'Growth: v0.1 → v2.2 in one morning',font=font(SANSB,44),fill=FG)
d.text((60,104),'Source lines (src/*.cls, bars) and checks ALL PASS (line) — from README growth table',font=font(SANS,24),fill=MUT)
x0,y0,x1,y1=110,820,1720,190; maxl=10000; maxc=850; bw=(x1-x0)/len(data)
for g in range(0,10001,2500):
    y=y0-(y0-y1)*g/maxl; d.line([x0,y,x1,y],fill=(48,54,61)); d.text((20,y-12),f'{g:,}',font=font(SANS,18),fill=MUT)
pts=[]
for i,(v,l,c) in enumerate(data):
    x=x0+i*bw+6; h=(y0-y1)*l/maxl
    d.rounded_rectangle([x,y0-h,x+bw-12,y0],6,fill=(31,111,235))
    pts.append((x+(bw-12)/2,y0-(y0-y1)*c/maxc))
    d.text((x+(bw-12)/2,y0+14),'v'+v,font=font(SANS,17),fill=MUT,anchor='ma')
d.line(pts,fill=GREEN,width=5)
for p in pts: d.ellipse([p[0]-6,p[1]-6,p[0]+6,p[1]+6],fill=GREEN)
d.text((pts[-1][0]-10,pts[-1][1]-52),'795 checks',font=font(SANSB,28),fill=GREEN,anchor='ra')
d.text((x1-10,y0-(y0-y1)*9594/maxl-44),'9,594 lines',font=font(SANSB,28),fill=CYAN,anchor='ra')
img.save(os.path.join(BASE,'07-growth-chart.png')); print('07-growth-chart.png',img.size)

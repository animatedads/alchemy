#!/usr/bin/env python3
"""make_soc_st.py HEADER - registers and bit fields of an STM32F1 out of ST's own device header (cmsis-device-f1, Apache 2.0) as the
REG lines of a .soc file.  Reset values, parts and pins are from the reference manual RM0008.
Architecture: Tom Dyer.  Code: Claude (Opus 5.6)."""
import re,sys
t=open(sys.argv[1],errors='replace').read()
structs={}
for body,name in re.findall(r'typedef struct\s*\{(.*?)\}\s*(\w+)_TypeDef;',t,re.S):
    off=0;regs=[]
    for l in body.split('\n'):
        m=re.match(r'\s*(__IO|__I|__O)?\s*(uint32_t|uint16_t|uint8_t)\s+(\w+)(\[(\w+)\])?;',l)
        if not m: continue
        size={'uint32_t':4,'uint16_t':2,'uint8_t':1}[m.group(2)]; n=int(m.group(5),0) if m.group(4) else 1
        for i in range(n):
            if not m.group(3).startswith('RESERVED'): regs.append((off,m.group(3)+(str(i+1) if m.group(4) and m.group(3)=='EXTICR' else str(i) if m.group(4) else '')))
            off+=size
    structs[name]=regs
base={}
for n,e in re.findall(r'#define\s+(\w+_BASE)\s+(.+?)(?:/\*.*)?\n',t): base[n]=re.sub(r'(\d|[A-Fa-f])UL\b',r'\1',e.strip())
def val(e):
    e=re.sub(r'\w+_BASE',lambda m:'('+str(val(base[m.group(0)]))+')' if m.group(0) in base else m.group(0),e); return eval(e.replace('UL',''))
pos=dict((a,int(b)) for a,b in re.findall(r'#define\s+(\w+)_Pos\s+\((\d+)U\)',t))
msk={}
for a,m,p in re.findall(r'#define\s+(\w+)_Msk\s+\((0x[0-9A-Fa-f]+)UL << (\w+)_Pos\)',t):
    if p in pos: msk[a]=int(m,16)<<pos[p]
fields={}
for k,m in msk.items(): fields.setdefault(k,m)
reset={'RCC_CR':0x83,'RCC_AHBENR':0x14,'RCC_CSR':0x0C000000,'FLASH_ACR':0x30,'FLASH_CR':0x80,'FLASH_OBR':0x03FFFFFC,'IWDG_RLR':0xFFF,'DBGMCU_IDCODE':0x20036410,'RTC_PRLL':0x8000,'RTC_CRL':0x20,'RTC_ALRH':0xFFFF,'RTC_ALRL':0xFFFF,'BKP_CSR':0}
insts=re.findall(r'#define\s+(\w+)\s+\(\((\w+)_TypeDef \*\)\s*(\w+_BASE)\)',t); out=[]
short=lambda n:re.sub(r'\d+$','',n)
for name,typ,b in insts:
    if typ not in structs or name in('USB','CAN1','OB','SDIO','ADC12_COMMON','ADC1_COMMON','ADC','CAN') : continue
    a=val(base[b])
    for off,r in structs[typ]:
        full=name+'_'+r; v=reset.get(full,0)
        if typ=='GPIO' and r in('CRL','CRH'): v=0x44444444
        if typ=='USART' and r=='SR': v=0xC0
        if typ=='SPI' and r=='SR': v=2
        if typ=='SPI' and r=='CRCPR': v=7
        if typ=='I2C' and r=='TRISE': v=2
        if typ=='ADC' and r=='HTR': v=0xFFF
        if typ=='WWDG' and r in('CR','CFR'): v=0x7F
        family={'ADC':'ADC','TIM':'TIM','GPIO':'GPIO','DMA_Channel':'DMA','DMA':'DMA'}.get(typ,typ)
        pre=[family+'_'+r+'_']
        if typ=='BKP': pre=['BKP_'+r+'_']
        f=[]
        for p in pre:
            for k,m in msk.items():
                if k.startswith(p):
                    lo=(m&-m).bit_length()-1; n=bin(m).count('1')
                    if m==((1<<n)-1)<<lo: f.append((lo,n,k[len(p):]))
        if typ=='TIM':
            if name!='TIM1' and r in('RCR','BDTR'): continue
            if r=='OR': continue
            if r=='ARR': v=0xFFFF
            f=[(lo,min(n,16),k) for lo,n,k in f]
            if r=='CR2' and name!='TIM1': f=[x for x in f if not re.match('OIS|CCPC|CCUS',x[2])]
            if r=='CCER' and name!='TIM1': f=[x for x in f if not re.search('N[EP]$',x[2])]
            if r=='DIER' and name!='TIM1': f=[x for x in f if x[2] not in('BIE','COMIE','COMDE')]
            if r=='SR' and name!='TIM1': f=[x for x in f if x[2] not in('BIF','COMIF')]
            if r.startswith('CCMR'): f=[x for x in f if not x[2].startswith('IC')]
        if typ=='CRC' and r=='DR': v=0xFFFFFFFF
        if typ=='CRC' and r in('IDR','CR'): f=[(0,8,'IDR')] if r=='IDR' else [(0,1,'RESET')]
        if typ=='ADC': f=[(lo,n,{'EOS':'EOC','JEOS':'JEOC','EOSIE':'EOCIE','JEOSIE':'JEOCIE'}.get(k,k)) for lo,n,k in f]
        if typ=='RCC' and r=='CR': v=0x83
        if name=='DBGMCU' and r=='IDCODE': f=[(0,12,'DEV_ID'),(16,16,'REV_ID')]
        f.sort(key=lambda x:(x[0],-x[1])); keep=[];used=0
        for lo,n,k in f:
            m=((1<<n)-1)<<lo
            if used&m: continue
            used|=m; keep.append('%s:%d:%d'%(k,lo,n))
        out.append((a+off,'REG %08X %s %X 4 | %s'%(a+off,full,v,' '.join(keep))))
b=val(base['CAN1_BASE'])      # bxCAN: the header has arrays of mailboxes, so its registers are listed here
def can(o,r,v,pre):
    f=sorted((((m&-m).bit_length()-1,bin(m).count('1'),k[len(pre):]) for k,m in msk.items() if k.startswith(pre)),key=lambda x:(x[0],-x[1])); keep=[];used=0
    if r in('FM1R','FS1R','FFA1R','FA1R'): f=[(i,1,{'FM1R':'FBM','FS1R':'FSC','FFA1R':'FFA','FA1R':'FACT'}[r]+str(i)) for i in range(14)]
    if r[0]=='F' and r[1].isdigit(): f=[(0,32,'FB')]
    if r=='FMR': f=[(0,1,'FINIT')]
    for lo,n,k in f:
        m=((1<<n)-1)<<lo
        if k in('TME','LOW') or used&m: continue
        used|=m; keep.append('%s:%d:%d'%(k,lo,n))
    out.append((b+o,'REG %08X CAN1_%s %X 4 | %s'%(b+o,r,v,' '.join(keep))))
for o,r,v in((0,'MCR',0x10002),(4,'MSR',0xC02),(8,'TSR',0x1C000000),(12,'RF0R',0),(16,'RF1R',0),(20,'IER',0),(24,'ESR',0),(28,'BTR',0x01230000),(0x200,'FMR',1),(0x204,'FM1R',0),(0x20C,'FS1R',0),(0x214,'FFA1R',0),(0x21C,'FA1R',0)): can(o,r,v,'CAN_'+r+'_')
for i in range(3):
    for k,r in enumerate(('TI%dR','TDT%dR','TDL%dR','TDH%dR')): can(0x180+16*i+4*k,r%i,0,'CAN_'+r%0+'_')
for i in range(2):
    for k,r in enumerate(('RI%dR','RDT%dR','RDL%dR','RDH%dR')): can(0x1B0+16*i+4*k,r%i,0,'CAN_'+r%0+'_')
for i in range(14):
    for k in(1,2): can(0x240+8*i+4*k-4,'F%dR%d'%(i,k),0,'-')
arm="""E0001000 DWT_CTRL 1073741824 CYCCNTENA:0:1
E0001004 DWT_CYCCNT 0 CYCCNT:0:32
E000E010 SYST_CSR 0 ENABLE:0:1 TICKINT:1:1 CLKSOURCE:2:1 COUNTFLAG:16:1
E000E014 SYST_RVR 0 RELOAD:0:24
E000E018 SYST_CVR 0 CURRENT:0:24
E000E01C SYST_CALIB 1073750824 TENMS:0:24 SKEW:30:1
E000ED00 SCB_CPUID 1092600369 REVISION:0:4 PARTNO:4:12 VARIANT:20:4 IMPLEMENTER:24:8
E000ED04 SCB_ICSR 0 VECTACTIVE:0:9 RETTOBASE:11:1 VECTPENDING:12:10 ISRPENDING:22:1 PENDSTCLR:25:1 PENDSTSET:26:1 PENDSVCLR:27:1 PENDSVSET:28:1 NMIPENDSET:31:1
E000ED08 SCB_VTOR 0 TBLOFF:7:23
E000ED0C SCB_AIRCR 4194631680 VECTRESET:0:1 VECTCLRACTIVE:1:1 SYSRESETREQ:2:1 PRIGROUP:8:3 VECTKEY:16:16
E000ED10 SCB_SCR 0 SLEEPONEXIT:1:1 SLEEPDEEP:2:1 SEVONPEND:4:1
E000ED14 SCB_CCR 512 NONBASETHRDENA:0:1 USERSETMPEND:1:1 UNALIGN_TRP:3:1 DIV_0_TRP:4:1 BFHFNMIGN:8:1 STKALIGN:9:1
E000ED18 SCB_SHPR1 0 PRI_4:0:8 PRI_5:8:8 PRI_6:16:8
E000ED1C SCB_SHPR2 0 PRI_11:24:8
E000ED20 SCB_SHPR3 0 PRI_12:0:8 PRI_14:16:8 PRI_15:24:8
E000ED24 SCB_SHCSR 0 MEMFAULTACT:0:1 BUSFAULTACT:1:1 USGFAULTACT:3:1 SVCALLACT:7:1 MONITORACT:8:1 PENDSVACT:10:1 SYSTICKACT:11:1 USGFAULTPENDED:12:1 MEMFAULTPENDED:13:1 BUSFAULTPENDED:14:1 SVCALLPENDED:15:1 MEMFAULTENA:16:1 BUSFAULTENA:17:1 USGFAULTENA:18:1
E000ED28 SCB_CFSR 0 MMFSR:0:8 BFSR:8:8 UFSR:16:16
E000ED2C SCB_HFSR 0 VECTTBL:1:1 FORCED:30:1
E000ED34 SCB_MMFAR 0 ADDRESS:0:32
E000ED38 SCB_BFAR 0 ADDRESS:0:32
E000EDFC DEMCR 0 VC_CORERESET:0:1 TRCENA:24:1
E000EF00 NVIC_STIR 0 INTID:0:9"""
for l in arm.split('\n'):
    a,n,v,f=l.split(' ',3); out.append((int(a,16),'REG %s %s %X 4 | %s'%(a,n,int(v),f)))
irqs=max(int(i) for n,i in re.findall(r'^\s+(\w+)_IRQn\s+=\s+(-?\d+)',t,re.M))+1
for b,n in((0xE000E100,'ISER'),(0xE000E180,'ICER'),(0xE000E200,'ISPR'),(0xE000E280,'ICPR'),(0xE000E300,'IABR')):
    for i in range((irqs+31)//32): out.append((b+4*i,'REG %08X NVIC_%s%d 0 4 | IRQ:0:%d'%(b+4*i,n,i,min(32,irqs-32*i))))
for i in range((irqs+3)//4): out.append((0xE000E400+4*i,'REG %08X NVIC_IPR%d 0 4 | %s'%(0xE000E400+4*i,i,' '.join('PRI_%d:%d:8'%(4*i+k,8*k) for k in range(4) if 4*i+k<irqs))))
seen=set()
for a,l in sorted(out):
    if a in seen: continue
    seen.add(a); print(l)
for n,i in re.findall(r'^\s+(\w+)_IRQn\s+=\s+(-?\d+)',t,re.M): print('VECTOR %d %s'%(16+int(i),n))
print('VECTOR 1 Reset')

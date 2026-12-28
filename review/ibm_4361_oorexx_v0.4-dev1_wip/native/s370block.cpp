/* A block of S/370 instructions in one call: the same machine as S370Cpu.cls, for the times when nobody looks under the bonnet.
 *
 * It works in the storage of the ooRexx machine itself (the data of its MutableBuffer) and knows only the good case. Before anything
 * irregular -- a page fault, protection, a bad operand, an overflow that interrupts, input and output, an operation not in this file --
 * it returns with the machine exactly in front of that instruction, and ooRexx executes it. So every interruption is still made in one
 * place, and S370Cpu.cls stays the definition of the machine; tests/test_block.rex holds both against each other.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  Source: IBM System/370 Principles of Operation, GA22-7000.
 */
#include <oorexxapi.h>
#include <stdint.h>
#include <string.h>
#include <stdio.h>
#include <map>
#include <string>
typedef uint8_t u8; typedef uint32_t u32; typedef uint64_t u64; typedef int32_t s32; typedef int64_t s64;
typedef unsigned __int128 u128; typedef __int128 s128;
#define A24 0xFFFFFFu

#define MANY 0xFFFFFFFFu
struct Look { u32 gen; u8 *at; };                          /* one 2 KB block of virtual storage */

struct Machine {
  Look lr[8192], lw[8192];
  u32 gen, stamp[8192], keyed[8192], callNo;
  u32 ownR[8192], ownW[8192], ownG[8192];                  /* which virtual block looks at a real one: number+1, or MANY */
  u32 kC0,kC1,kKey,kDat,kPrefix; s64 seenEpoch;            /* what the lookasides were made for */
  u8 *m, *keys, *known;                                    /* storage; a key for each 2 KB; what ooRexx has looked up (8192) and decoded (8192) */
  u32 r[16], c[16]; u64 f[4]; bool newC, newF, calm; u32 ext;
  u32 ia, cc, pm, pkey, amwp, smask, ecm, dat, prefix; s64 ic, stop, limit, skew, ctmr, ctmrIc, itIc, due; s128 todbase, ckc;
  std::string dirty, fresh;
  u32 absolute(u32 a) { a&=A24; if(!prefix) return a; if((a>>12)==0) return a+prefix; if((a>>12)==(prefix>>12)) return a&4095; return a; }
  static u32 get4(const u8 *p) { return (u32)p[0]<<24|(u32)p[1]<<16|(u32)p[2]<<8|p[3]; }
  static u32 get2(const u8 *p) { return (u32)p[0]<<8|p[1]; }
  static void put4(u8 *p,u32 v) { p[0]=v>>24; p[1]=v>>16; p[2]=v>>8; p[3]=v; }
  static u64 get8(const u8 *p) { return (u64)get4(p)<<32|get4(p+4); }
  static void put8(u8 *p,u64 v) { put4(p,v>>32); put4(p+4,(u32)v); }

  bool real(u32 v, u32 &out) {                             /* false: ooRexx finds out why */
    if(!dat) { out=v; return true; }
    u32 t=(c[0]>>19)&31, ps, ss;        /* CR0 bits 8 to 12 */
    if((t>>3)==1) ps=2048; else if((t>>3)==2) ps=4096; else return false;
    if((t&3)==0) ss=65536; else if((t&3)==2) ss=1048576; else return false;
    u32 sx=v/ss; if(sx/(1048576/ss)>(c[1]>>24)) return false;
    u32 e=get4(m+absolute((c[1]&0xFFFFC0)+sx*4)); if(e&1) return false;
    u32 px=(v%ss)/ps; if(px*16/(ss/ps)>(e>>28)) return false;
    u32 p=get2(m+absolute((e&0xFFFFF8)+px*2));
    if(ps==4096) { if(p&8) return false; if((p&7)>>1) return false; out=((p>>4)<<12)|(v&4095); return true; }
    if(p&4) return false; out=((p>>3)<<11)|(v&2047); return true;
  }
  void context() { if(kC0!=(c[0]&0xF80000)||kC1!=c[1]||kKey!=pkey||kDat!=dat||kPrefix!=prefix) { kC0=c[0]&0xF80000; kC1=c[1]; kKey=pkey; kDat=dat; kPrefix=prefix; gen++; } }
  static void list(std::string &t,u32 v) { t+=' '; t+=std::to_string(v); }
  void own(u32 *t,u32 q,u32 b) { if(ownG[q]!=gen) { ownG[q]=gen; ownR[q]=ownW[q]=0; } t[q]=(t[q]&&t[q]!=b+1)?MANY:b+1; }
  /* the key of a real block has changed: whoever looks at it has to look again, here and in ooRexx */
  void newKey(u32 q,u32 k) {
    keys[q]=(u8)k;
    if(ownG[q]==gen) { if(ownR[q]==MANY||ownW[q]==MANY) gen++; else { if(ownR[q]) lr[ownR[q]-1].gen=0; if(ownW[q]) lw[ownW[q]-1].gen=0; ownR[q]=ownW[q]=0; } }
    if(!known[q]||keyed[q]==callNo) return; keyed[q]=callNo; list(fresh,q+1);
  }
  u8 *fillR(u32 b) {
    u32 a; if(!real(b<<11,a)) return 0; a=absolute(a); u32 k=keys[a>>11];
    if(pkey) if((k>>4)!=pkey) if(k&8) return 0;
    if(!(k&4)) keys[a>>11]=k|4;
    own(ownR,a>>11,b); lr[b].gen=gen; return lr[b].at=m+(a&~2047u);
  }
  u8 *fillW(u32 b) {
    u32 a; if(!real(b<<11,a)) return 0; a=absolute(a); u32 k=keys[a>>11];
    if(pkey) if((k>>4)!=pkey) return 0;
    if((k&6)!=6||(k&1)) keys[a>>11]=(k&0xF8)|6;
    own(ownW,a>>11,b); lw[b].gen=gen; return lw[b].at=m+(a&~2047u);
  }
  inline u8 *R(u32 ea) { u32 b=ea>>11; u8 *p=lr[b].gen==gen?lr[b].at:fillR(b); return p?p+(ea&2047):0; }
  inline u8 *W(u32 ea) { u32 b=ea>>11; u8 *p=lw[b].gen==gen?lw[b].at:fillW(b); return p?p+(ea&2047):0; }
  /* storage under instructions that ooRexx has decoded: it is told which blocks were written */
  void wrote(u8 *p) { u32 b=(u32)((p-m)>>11); if(stamp[b]==callNo) return; stamp[b]=callNo; if(known[8192+b]) list(dirty,b); }

  bool fetch(u32 ea,u32 n,u8 *to) {
    while(n) { ea&=A24; u32 k=2048-(ea&2047); if(k>n) k=n; u8 *p=R(ea); if(!p) return false; memcpy(to,p,k); to+=k; ea+=k; n-=k; } return true;
  }
  bool canStore(u32 ea,u32 n) { u32 a=ea>>11, z=(ea+n-1)>>11; for(;a<=z;a++) if(!W((a&8191)<<11)) return false; return true; }
  bool store(u32 ea,const u8 *v,u32 n) {
    if(!canStore(ea,n)) return false;
    while(n) { ea&=A24; u32 k=2048-(ea&2047); if(k>n) k=n; u8 *p=W(ea); memcpy(p,v,k); wrote(p); v+=k; ea+=k; n-=k; } return true;
  }
  bool word(u32 ea,u32 &v) { if((ea&2047)<2045) { u8 *p=R(ea); if(!p) return false; v=get4(p); return true; } u8 b[4]; if(!fetch(ea,4,b)) return false; v=get4(b); return true; }
  bool half(u32 ea,s32 &v) { if((ea&2047)<2047) { u8 *p=R(ea); if(!p) return false; v=(int16_t)get2(p); return true; } u8 b[2]; if(!fetch(ea,2,b)) return false; v=(int16_t)get2(b); return true; }
  bool putWord(u32 ea,u32 v) { if((ea&2047)<2045) { u8 *p=W(ea); if(!p) return false; put4(p,v); wrote(p); return true; } u8 b[4]; put4(b,v); return store(ea,b,4); }

  static bool within(u32 v,u32 w) { return v==w||(v&~w&255)==0; }                       /* mask v allows nothing that w does not */
  void pswBytes(u8 *p,u32 code,u32 at,u32 ilc) {
    p[0]=smask; p[1]=pkey<<4|amwp; if(ecm) { p[2]=cc<<4|pm; p[3]=0; put4(p+4,at); } else { p[2]=code>>8; p[3]=code; p[4]=ilc<<6|cc<<4|pm; p[5]=at>>16; p[6]=at>>8; p[7]=at; }
  }
  static bool goodPsw(const u8 *s) { if(!((s[1]>>3)&1)) return true; return !(s[0]&0xB8) && s[2]<64 && !s[3] && !s[4]; }
  void takePsw(const u8 *s) {
    u32 was=smask, mode=ecm; smask=s[0]; pkey=s[1]>>4; amwp=s[1]&15; ecm=amwp>7;
    if(ecm) { cc=(s[2]>>4)&3; pm=s[2]&15; dat=(smask>>2)&1; } else { cc=(s[4]>>4)&3; pm=s[4]&15; dat=0; }
    ia=(u32)s[5]<<16|(u32)s[6]<<8|s[7]; context();
    if(!(ecm==mode && (amwp&3)<2 && within(smask,was))) stop=ic;                        /* more may be allowed than before */
  }
  bool newMask(u32 v) { if(ecm) { if(v&0xB8) return false; dat=(v>>2)&1; } bool quiet=within(v,smask); smask=v; context(); if(!quiet) stop=ic; return true; }

  /* packed decimal up to 31 digits; false when a digit or a sign is not one */
  static bool packed(const u8 *p,u32 n,s128 &v,bool &neg) {
    u128 a=0; for(u32 i=0;i<n;i++) { u32 h=p[i]>>4,l=p[i]&15; if(h>9) return false; a=a*10+h; if(i<n-1) { if(l>9) return false; a=a*10+l; } else { if(l<10) return false; neg=(l==11||l==13); } }
    v=(s128)a; if(neg) v=-v; return true;
  }
  static void pack(u8 *p,u32 n,u128 a,bool neg) { u32 l=neg?13:12; for(u32 i=n;i-->0;) { p[i]=(u8)((u32)(a%10)<<4|l); a/=10; l=(u32)(a%10); a/=10; } }
  static u128 ten(u32 n) { u128 t=1; while(n--) t*=10; return t; }

  /* hexadecimal floating point, digit for digit as S370Float.cls; false where that has a program interruption, and then ooRexx does it */
  struct Hex { bool s; int e; u128 x; };                   /* the fraction as a whole number of n hexadecimal digits */
  static u128 dig(int n) { return (u128)1<<(4*n); }
  Hex open(u64 a,u64 low,int n) { Hex h; h.s=a>>63; h.e=(int)(a>>56)&127; h.x=a&0xFFFFFFFFFFFFFFull; if(n==6) h.x>>=32; if(n==28) h.x=h.x<<56|(low&0xFFFFFFFFFFFFFFull); return h; }
  void zero(u32 r1,int n) { newF=true; if(n==6) f[r1/2]=(u32)f[r1/2]; else f[r1/2]=0; if(n==28) f[r1/2+1]=0; }
  bool pack(u32 r1,bool g,int e,u128 v,int n,int k) {      /* k: the condition code, or -1 */
    if(e>127) return false; if(e<0) { if(pm&2) return false; if(k>=0) cc=0; zero(r1,n); return true; }
    if(k>=0) cc=(u32)k; newF=true; u64 h=(u64)g<<63|(u64)e<<56;
    if(n==6) f[r1/2]=h|(u64)v<<32|(u32)f[r1/2]; else if(n==14) f[r1/2]=h|(u64)v;
    else { f[r1/2]=h|(u64)(v>>56); f[r1/2+1]=(u64)g<<63|(u64)((e+114)&127)<<56|((u64)v&0xFFFFFFFFFFFFFFull); } return true;
  }
  static u128 shift(u128 v,int d,int n) { if(d>n+2) d=n+2; return d>=32?0:v>>(4*d); }
  bool fadd(u32 r1,Hex a,Hex b,bool minus,int n,bool normal,bool compare) {
    if(minus) b.s=!b.s; int e=a.e; u128 v=a.x<<4, y=b.x<<4; if(e<b.e) { v=shift(v,b.e-e,n); e=b.e; } else if(b.e<e) y=shift(y,e-b.e,n);
    s128 t=(a.s?-(s128)v:(s128)v)+(b.s?-(s128)y:(s128)y); bool g=t<0; u128 z=g?-t:t; int k=!z?0:2-g; if(compare) { cc=(u32)k; return true; }
    if(z>=dig(n+1)) { z>>=4; e++; }
    if(!z) { if(pm&1) return false; cc=0; zero(r1,n); return true; }
    if(normal) while(z<dig(n)) { z<<=4; e--; }
    return pack(r1,g,e,z>>4,n,k);
  }
  bool fmul(u32 r1,Hex a,Hex b,int n,int m) {
    if(!a.x||!b.x) { zero(r1,m); return true; } int e=a.e+b.e-64; while(a.x<dig(n-1)) { a.x<<=4; e--; } while(b.x<dig(n-1)) { b.x<<=4; e--; }
    u128 z=a.x*b.x; if(z<dig(2*n-1)) { z<<=4; e--; } if(2*n>m) z>>=4*(2*n-m); else z<<=4*(m-2*n); return pack(r1,a.s!=b.s,e,z,m,-1);
  }
  bool fdiv(u32 r1,Hex a,Hex b,int n) {
    if(!b.x) return false; if(!a.x) { zero(r1,n); return true; } int e=a.e,g=b.e; while(a.x<dig(n-1)) { a.x<<=4; e--; } while(b.x<dig(n-1)) { b.x<<=4; g--; }
    e=e-g+64; u128 z; if(a.x>=b.x) { z=(a.x<<(4*(n-1)))/b.x; e++; } else z=(a.x<<(4*n))/b.x; return pack(r1,a.s!=b.s,e,z,n,-1);
  }
  bool one(const u8 *s,bool ex);
  void run(); bool nothingDue();
};

#define EA(q) ((((q)[2]>>4)?r[(q)[2]>>4]:0)+(((u32)(q)[2]&15)<<8|(q)[3]))
#define NEXT do { ia=nia; return true; } while(0)
#define NO return false
#define TEST(v) ((v)==0?0:(s32)(v)<0?1:2)
#define NEED(e) do { if(!(e)) NO; } while(0)

/* one instruction. false: not done, and nothing has been changed */
bool Machine::one(const u8 *s,bool ex) {
  u32 op=s[0], len=op<64?2:op<192?4:6, il=ex?4:len, nia=(ia+il)&A24, r1=s[1]>>4, r2=s[1]&15, ea=0, w=0; s32 h=0; s64 t;
  if(op>=64&&op<128) ea=((r2?r[r2]:0)+EA(s))&A24; else if(op>=128) ea=EA(s)&A24;
  switch(op) {
  /* branches */
  case 0x07: if(((8>>cc)&r1)&&r2) { ia=r[r2]&A24; return true; } NEXT;
  case 0x47: if((8>>cc)&r1) { ia=ea; return true; } NEXT;
  case 0x05: w=r[r2]&A24; r[r1]=(il/2)<<30|cc<<28|pm<<24|nia; ia=r2?w:nia; return true;
  case 0x45: r[r1]=(il/2)<<30|cc<<28|pm<<24|nia; ia=ea; return true;
  case 0x0D: w=r[r2]&A24; r[r1]=nia; ia=r2?w:nia; return true;
  case 0x4D: r[r1]=nia; ia=ea; return true;
  case 0x06: w=r[r2]&A24; r[r1]--; ia=(r[r1]&&r2)?w:nia; return true;
  case 0x46: r[r1]--; ia=r[r1]?ea:nia; return true;
  case 0x86: case 0x87: { s32 z=(s32)r[r2|1]; u32 v=r[r1]+r[r2]; bool g=(s32)v>z; r[r1]=v; ia=(g==(op==0x86))?ea:nia; return true; }
  /* loads and stores */
  case 0x18: r[r1]=r[r2]; NEXT;
  case 0x41: r[r1]=ea; NEXT;
  case 0x58: NEED(word(ea,w)); r[r1]=w; NEXT;
  case 0x50: NEED(putWord(ea,r[r1])); NEXT;
  case 0x48: NEED(half(ea,h)); r[r1]=(u32)h; NEXT;
  case 0x40: { u8 b[2]={(u8)(r[r1]>>8),(u8)r[r1]}; NEED(store(ea,b,2)); NEXT; }
  case 0x42: { u8 *p=W(ea); NEED(p); *p=(u8)r[r1]; wrote(p); NEXT; }
  case 0x43: { u8 *p=R(ea); NEED(p); r[r1]=(r[r1]&~255u)|*p; NEXT; }
  case 0x12: r[r1]=r[r2]; cc=TEST(r[r1]); NEXT;
  case 0x10: w=r[r2]; if(w==0x80000000u) { if(pm&8) NO; r[r1]=w; cc=3; NEXT; } if(w>>31) w=-w; r[r1]=w; cc=w?2:0; NEXT;
  case 0x11: w=r[r2]; if(!(w>>31)) w=-w; r[r1]=w; cc=w!=0; NEXT;
  case 0x13: w=r[r2]; if(w==0x80000000u) { if(pm&8) NO; r[r1]=w; cc=3; NEXT; } r[r1]=-w; cc=TEST(r[r1]); NEXT;
  case 0x98: { u32 n=((r2-r1)&15)+1; u8 b[64]; NEED(fetch(ea,n*4,b)); for(u32 i=0;i<n;i++) r[(r1+i)&15]=get4(b+4*i); NEXT; }
  case 0x90: { u32 n=((r2-r1)&15)+1; u8 b[64]; for(u32 i=0;i<n;i++) put4(b+4*i,r[(r1+i)&15]); NEED(store(ea,b,n*4)); NEXT; }
  case 0xBF: case 0xBE: case 0xBD: {
    u8 a[4],b[4]; u32 n=0,k=0; put4(a,r[r1]); for(u32 i=0;i<4;i++) if(r2&(8>>i)) n++;
    if(op==0xBE) { if(!n) NEXT; for(u32 i=0;i<4;i++) if(r2&(8>>i)) b[k++]=a[i]; NEED(store(ea,b,n)); NEXT; }
    if(!n) { NEED(R(ea)); cc=0; NEXT; }
    NEED(fetch(ea,n,b));
    if(op==0xBD) { cc=0; for(u32 i=0;i<4;i++) if(r2&(8>>i)) { if(a[i]!=b[k]) { cc=a[i]<b[k]?1:2; break; } k++; } NEXT; }
    u32 any=0; for(u32 i=0;i<4;i++) if(r2&(8>>i)) { any|=b[k]; a[i]=b[k++]; } r[r1]=get4(a); cc=!any?0:b[0]&0x80?1:2; NEXT; }
  /* binary arithmetic */
  case 0x1A: t=(s64)(s32)r[r1]+(s32)r[r2]; goto setx;
  case 0x5A: NEED(word(ea,w)); t=(s64)(s32)r[r1]+(s32)w; goto setx;
  case 0x4A: NEED(half(ea,h)); t=(s64)(s32)r[r1]+h; goto setx;
  case 0x1B: t=(s64)(s32)r[r1]-(s32)r[r2]; goto setx;
  case 0x5B: NEED(word(ea,w)); t=(s64)(s32)r[r1]-(s32)w; goto setx;
  case 0x4B: NEED(half(ea,h)); t=(s64)(s32)r[r1]-h; goto setx;
  setx: if(t!=(s32)t) { if(pm&8) NO; r[r1]=(u32)t; cc=3; NEXT; } r[r1]=(u32)t; cc=TEST(r[r1]); NEXT;
  case 0x1E: w=r[r2]; goto addl;
  case 0x5E: NEED(word(ea,w));
  addl: { u64 v=(u64)r[r1]+w; r[r1]=(u32)v; cc=(v>>32?2:0)+(r[r1]!=0); NEXT; }
  case 0x1F: w=r[r2]; goto subl;
  case 0x5F: NEED(word(ea,w));
  subl: { u32 v=r[r1]; r[r1]=v-w; cc=v<w?1:v==w?2:3; NEXT; }
  case 0x19: h=(s32)r[r2]; goto cmp;
  case 0x59: NEED(word(ea,w)); h=(s32)w; goto cmp;
  case 0x49: NEED(half(ea,h));
  cmp: cc=(s32)r[r1]==h?0:(s32)r[r1]<h?1:2; NEXT;
  case 0x15: w=r[r2]; goto cmpl;
  case 0x55: NEED(word(ea,w));
  cmpl: cc=r[r1]==w?0:r[r1]<w?1:2; NEXT;
  case 0x1C: w=r[r2]; goto mult;
  case 0x5C: NEED(word(ea,w));
  mult: if(r1&1) NO; t=(s64)(s32)r[r1+1]*(s32)w; r[r1]=(u32)((u64)t>>32); r[r1+1]=(u32)t; NEXT;
  case 0x4C: NEED(half(ea,h)); r[r1]=(u32)((s64)(s32)r[r1]*h); NEXT;
  case 0x1D: w=r[r2]; goto divd;
  case 0x5D: NEED(word(ea,w));
  divd: { if((r1&1)||!w) NO; s64 v=(s64)((u64)r[r1]<<32|r[r1+1]); s32 d=(s32)w; if(d==-1&&v==INT64_MIN) NO; s64 q=v/d; if(q!=(s32)q) NO; r[r1]=(u32)(v%d); r[r1+1]=(u32)q; NEXT; }
  /* logic */
  case 0x14: r[r1]&=r[r2]; cc=r[r1]!=0; NEXT;
  case 0x16: r[r1]|=r[r2]; cc=r[r1]!=0; NEXT;
  case 0x17: r[r1]^=r[r2]; cc=r[r1]!=0; NEXT;
  case 0x54: NEED(word(ea,w)); r[r1]&=w; cc=r[r1]!=0; NEXT;
  case 0x56: NEED(word(ea,w)); r[r1]|=w; cc=r[r1]!=0; NEXT;
  case 0x57: NEED(word(ea,w)); r[r1]^=w; cc=r[r1]!=0; NEXT;
  case 0x91: { u8 *p=R(ea); NEED(p); w=*p&s[1]; cc=!w?0:w==s[1]?3:1; NEXT; }
  case 0x95: { u8 *p=R(ea); NEED(p); cc=*p==s[1]?0:*p<s[1]?1:2; NEXT; }
  case 0x92: { u8 *p=W(ea); NEED(p); *p=s[1]; wrote(p); NEXT; }
  case 0x94: case 0x96: case 0x97: { u8 *q=R(ea); NEED(q); u8 *p=W(ea); NEED(p); w=op==0x94?*p&s[1]:op==0x96?*p|s[1]:*p^s[1]; *p=(u8)w; wrote(p); cc=w!=0; NEXT; }
  case 0x93: { u8 *q=R(ea); NEED(q); u8 *p=W(ea); NEED(p); cc=*p>>7; *p=255; wrote(p); NEXT; }
  /* shifts */
  case 0x88: w=ea&63; r[r1]=w>31?0:r[r1]>>w; NEXT;
  case 0x89: w=ea&63; r[r1]=w>31?0:r[r1]<<w; NEXT;
  case 0x8A: w=ea&63; r[r1]=(u32)((s32)r[r1]>>(w>31?31:w)); cc=TEST(r[r1]); NEXT;
  case 0x8B: { w=ea&63; u32 v=r[r1], sg=v&0x80000000u, y=v&0x7FFFFFFF; u128 a=(u128)y<<w; u32 z=(u32)a&0x7FFFFFFF; u128 l=a>>31; bool lost=sg?l!=(((u128)1<<w)-1):l!=0;
    if(lost&&(pm&8)) NO; r[r1]=sg|z; cc=lost?3:sg?1:r[r1]?2:0; NEXT; }
  case 0x8C: case 0x8D: case 0x8E: case 0x8F: {
    if(r1&1) NO; w=ea&63; u64 v=(u64)r[r1]<<32|r[r1+1]; u32 k=cc;
    if(op==0x8C) v>>=w; else if(op==0x8D) v<<=w; else if(op==0x8E) { v=(u64)((s64)v>>w); k=!v?0:(s64)v<0?1:2; }
    else { u64 sg=v&(1ull<<63), y=v&~(1ull<<63); u128 a=(u128)y<<w; u64 z=(u64)a&~(1ull<<63); u128 l=a>>63; bool lost=sg?l!=(((u128)1<<w)-1):l!=0; if(lost&&(pm&8)) NO; v=sg|z; k=lost?3:sg?1:v?2:0; }
    r[r1]=(u32)(v>>32); r[r1+1]=(u32)v; cc=k; NEXT; }
  /* storage to storage */
  case 0xD2: { u32 n=s[1]+1u, eb=EA(s+2)&A24; u8 b[256];
    if((ea&2047)+n<=2048&&(eb&2047)+n<=2048) { u8 *q=R(eb); NEED(q); u8 *p=W(ea); NEED(p); u32 k=ea-eb; if(k>0&&k<n) for(u32 i=0;i<n;i++) p[i]=i<k?q[i]:p[i-k]; else memmove(p,q,n); wrote(p); NEXT; }
    NEED(fetch(eb,n,b)); { u32 k=ea-eb; if(k>0&&k<n) for(u32 i=k;i<n;i++) b[i]=b[i-k]; } NEED(store(ea,b,n)); NEXT; }
  case 0xD5: { u32 n=s[1]+1u, eb=EA(s+2)&A24; u8 a[256],b[256]; const u8 *p=a,*q=b;
    if((ea&2047)+n<=2048) NEED(p=R(ea)); else NEED(fetch(ea,n,a)); if((eb&2047)+n<=2048) NEED(q=R(eb)); else NEED(fetch(eb,n,b));
    int k=memcmp(p,q,n); cc=!k?0:k<0?1:2; NEXT; }
  case 0xD4: case 0xD6: case 0xD7: case 0xD1: case 0xD3: { u32 n=s[1]+1u, eb=EA(s+2)&A24, any=0; u8 a[256],b[256];
    if(op==0xD7&&ea==eb) { memset(a,0,n); NEED(store(ea,a,n)); cc=0; NEXT; }
    NEED(fetch(ea,n,a)); NEED(fetch(eb,n,b)); u32 k=ea-eb; bool over=k>0&&k<n;
    for(u32 i=0;i<n;i++) { u8 y=over&&i>=k?a[i-k]:b[i]; switch(op) { case 0xD4: a[i]&=y; break; case 0xD6: a[i]|=y; break; case 0xD7: a[i]^=y; break; case 0xD1: a[i]=(a[i]&0xF0)|(y&15); break; default: a[i]=(a[i]&15)|(y&0xF0); } any|=a[i]; }
    NEED(store(ea,a,n)); if(op!=0xD1&&op!=0xD3) cc=any!=0; NEXT; }
  case 0xE8: { u32 n=s[1]+1u, eb=(EA(s+2)-n+1)&A24; u8 a[256],b[256]; NEED(fetch(eb,n,b)); for(u32 i=0;i<n;i++) a[i]=b[n-1-i]; NEED(store(ea,a,n)); NEXT; }
  case 0xDC: { u32 n=s[1]+1u, eb=EA(s+2)&A24, k; u8 a[256],b[256]; NEED(fetch(ea,n,a)); NEED(fetch(eb,256,b)); k=(eb-ea)&A24; if(k<n||k>16777216-256) NO; for(u32 i=0;i<n;i++) a[i]=b[a[i]]; NEED(store(ea,a,n)); NEXT; }
  case 0xDD: { u32 n=s[1]+1u, eb=EA(s+2)&A24, i; u8 a[256],b[256]; NEED(fetch(ea,n,a)); NEED(fetch(eb,256,b)); for(i=0;i<n;i++) if(b[a[i]]) break;
    if(i==n) { cc=0; NEXT; } r[1]=(r[1]&0xFF000000u)|((ea+i)&A24); r[2]=(r[2]&~255u)|b[a[i]]; cc=1+(i==n-1); NEXT; }
  case 0x0E: { if((r1|r2)&1) NO; u32 d=r[r1]&A24, y=r[r2]&A24, n=r[r1+1]&A24, k=r[r2+1]&A24, z=n==k?0:n<k?1:2, j=n<k?n:k; u8 pad=r[r2+1]>>24;
    if(j>1&&d>y&&d<y+j) z=3;
    if(z!=3) while(n) {
      j=2048-(d&2047); if(j>n) j=n; if(k) { if(j>k) j=k; if(j>2048-(y&2047)) j=2048-(y&2047); }
      u8 *q=0; if(k) NEED(q=R(y)); u8 *p=W(d); NEED(p); if(k) memmove(p,q,j); else memset(p,pad,j); wrote(p);
      d=(d+j)&A24; n-=j; if(k) { y=(y+j)&A24; k-=j; }
      r[r1]=d; r[r2]=y; r[r1+1]=(r[r1+1]&0xFF000000u)|n; r[r2+1]=(r[r2+1]&0xFF000000u)|k; }
    r[r1]=d; r[r2]=y; cc=z; NEXT; }
  case 0x0F: { if((r1|r2)&1) NO; u32 d=r[r1]&A24, y=r[r2]&A24, n=r[r1+1]&A24, k=r[r2+1]&A24, z=0; u8 pad=r[r2+1]>>24;
    while(n||k) {
      u32 j=2048,i; if(n) { if(j>n) j=n; if(j>2048-(d&2047)) j=2048-(d&2047); } if(k) { if(j>k) j=k; if(j>2048-(y&2047)) j=2048-(y&2047); }
      u8 *p=0,*q=0; if(n) NEED(p=R(d)); if(k) NEED(q=R(y));
      for(i=0;i<j;i++) { u8 u=p?p[i]:pad, v=q?q[i]:pad; if(u!=v) { z=u<v?1:2; break; } } j=i;
      if(n) { d=(d+j)&A24; n-=j; } if(k) { y=(y+j)&A24; k-=j; }
      r[r1]=d; r[r2]=y; r[r1+1]=(r[r1+1]&0xFF000000u)|n; r[r2+1]=(r[r2+1]&0xFF000000u)|k; if(z) break; }
    cc=z; NEXT; }
  /* decimal */
  case 0x4E: { u8 b[8]; w=r[r1]; pack(b,8,w>>31?(u32)-w:w,w>>31); NEED(store(ea,b,8)); NEXT; }
  case 0x4F: { u8 b[8]; s128 v; bool g; NEED(fetch(ea,8,b)); NEED(packed(b,8,v,g)); if(v>2147483647||v<-(s128)2147483648LL) NO; r[r1]=(u32)(s32)(s64)v; NEXT; }
  case 0xF0: case 0xF1: case 0xF2: case 0xF3: case 0xF8: case 0xF9: case 0xFA: case 0xFB: case 0xFC: case 0xFD: {
    u32 n=r1+1, k=r2+1, eb=EA(s+2)&A24; u8 a[16],b[16]; s128 x1=0,x2=0,v; bool na=false,nb=false,neg;
    if(op!=0xF0) NEED(fetch(eb,k,b)); NEED(fetch(ea,n,a));
    if(op==0xF1||op==0xF2||op==0xF3) { u8 o[16]; s32 i=(s32)n-1,j=(s32)k-1;
      if(op==0xF2) { o[i--]=(u8)(b[j]<<4|b[j]>>4); j--; for(;i>=0;i--) { u32 l=j>=0?b[j--]&15:0, u=j>=0?b[j--]&15:0; o[i]=(u8)(u<<4|l); } }
      else if(op==0xF3) { o[i--]=(u8)(b[j]<<4|b[j]>>4); j--; while(i>=0) { u32 v2=j>=0?b[j--]:0; o[i--]=0xF0|(v2&15); if(i>=0) o[i--]=(u8)(0xF0|v2>>4); } }
      else { u32 low=a[n-1]&15; for(;i>=0;i--) { u32 v2=j>=0?b[j--]:0; o[i]=(u8)((v2&15)<<4|low); low=v2>>4; } }
      NEED(store(ea,o,n)); NEXT; }
    if(op!=0xF8) NEED(packed(a,n,x1,na)); if(op!=0xF0) NEED(packed(b,k,x2,nb));
    if(op==0xFC||op==0xFD) { if(k>8||k>=n) NO;
      if(op==0xFC) { for(u32 i=0;i<k;i++) if(a[i]) NO; v=x1*x2; pack(a,n,v<0?-v:v,na!=nb); NEED(store(ea,a,n)); NEXT; }
      if(!x2) NO; s128 q=x1/x2,rest=x1%x2; if(q<0) q=-q; if(rest<0) rest=-rest; if((u128)q>=ten((n-k)*2-1)) NO; pack(a,n-k,q,na!=nb); pack(a+n-k,k,rest,na); NEED(store(ea,a,n)); NEXT; }
    if(op==0xF0) { u32 sh=eb&63; if(r2>9) NO; u128 u=x1<0?-x1:x1; if(sh>31) { sh=64-sh; u=(u+r2*ten(sh-1))/ten(sh); } else { if(u&&u>=ten(38-sh)) NO; u*=ten(sh); } v=x1<0?-(s128)u:(s128)u; neg=x1<0; }
    else if(op==0xF8) { v=x2; neg=nb; } else { v=op==0xFA?x1+x2:x1-x2; neg=v<0; }
    u32 z=!v?0:v<0?1:2; if(op==0xF9) { cc=z; NEXT; }
    u128 u=v<0?-v:v, lim=ten(n*2-1); if(u>=lim) { if(pm&4) NO; u%=lim; z=3; } else if(!v) neg=false;
    pack(a,n,u,neg); NEED(store(ea,a,n)); cc=z; NEXT; }
  case 0xDE: case 0xDF: { u32 n=s[1]+1u, eb=EA(s+2)&A24, j=0, mark=0; bool sig=false,any=false; u8 a[256],cur=0; NEED(fetch(ea,n,a)); u8 fill=a[0]; bool left=true;
    for(u32 i=0;i<n;i++) { u8 v=a[i];
      if(v==0x20||v==0x21) { u32 g; if(left) { u8 *p=R((eb+j)&A24); NEED(p); cur=*p; j++; g=cur>>4; } else g=cur&15; if(g>9) NO; bool first=left; left=!left;
        if(g) { any=true; if(!sig) mark=ea+i; sig=true; } a[i]=sig?0xF0|g:fill; if(v==0x21) sig=true;
        if(first&&(cur&15)>9) { left=true; u32 sg=cur&15; if(sg!=11&&sg!=13) sig=false; } }
      else if(v==0x22) { a[i]=fill; sig=false; any=false; } else if(!sig) a[i]=fill; }
    NEED(store(ea,a,n)); cc=!any?0:sig?1:2; if(op==0xDF&&mark) r[1]=(r[1]&0xFF000000u)|(mark&A24); NEXT; }
  /* floating point: what only moves */
  case 0x28: if((r1|r2)&9) NO; newF=true; f[r1/2]=f[r2/2]; NEXT;
  case 0x38: if((r1|r2)&9) NO; newF=true; f[r1/2]=(f[r2/2]&~0xFFFFFFFFull)|(u32)f[r1/2]; NEXT;
  case 0x68: { if(r1&9) NO; u8 b[8]; NEED(fetch(ea,8,b)); newF=true; f[r1/2]=get8(b); NEXT; }
  case 0x78: if(r1&9) NO; NEED(word(ea,w)); newF=true; f[r1/2]=(u64)w<<32|(u32)f[r1/2]; NEXT;
  case 0x60: { if(r1&9) NO; u8 b[8]; put8(b,f[r1/2]); NEED(store(ea,b,8)); NEXT; }
  case 0x70: if(r1&9) NO; { u8 b[4]; put4(b,(u32)(f[r1/2]>>32)); NEED(store(ea,b,4)); NEXT; }
  /* floating point: what calculates. MXR (26) has a product of 224 bits and stays in ooRexx */
  case 0x20: case 0x21: case 0x22: case 0x23: case 0x30: case 0x31: case 0x32: case 0x33: { if((r1|r2)&9) NO; u64 v=f[r2/2]; bool g=v>>63; switch(op&3) { case 0: g=false; break; case 1: g=true; break; case 3: g=!g; }
    v=(v&~(1ull<<63))|(u64)g<<63; bool any=v&0xFFFFFFFFFFFFFFull; newF=true; if(op>=0x30) { any=v&0xFFFFFF00000000ull; v=(v&~0xFFFFFFFFull)|(u32)f[r1/2]; } f[r1/2]=v; cc=!any?0:2-g; NEXT; }
  case 0x24: case 0x34: { if((r1|r2)&9) NO; int n=op==0x24?14:6; Hex h=open(f[r2/2],0,n); if(!h.x) { zero(r1,n); NEXT; } h.x<<=3; while(h.x<dig(n)) { h.x<<=4; h.e--; } NEED(pack(r1,h.s,h.e,h.x>>4,n,-1)); NEXT; }
  case 0x25: { if((r1&9)||(r2&11)) NO; Hex h=open(f[r2/2],f[r2/2+1],28); h.x=(h.x+8*dig(13))>>56; if(h.x>=dig(14)) { h.x>>=4; h.e++; } NEED(pack(r1,h.s,h.e,h.x,14,-1)); NEXT; }
  case 0x35: { if((r1|r2)&9) NO; Hex h=open(f[r2/2],0,14); h.x=(h.x+8*dig(7))>>32; if(h.x>=dig(6)) { h.x>>=4; h.e++; } NEED(pack(r1,h.s,h.e,h.x,6,-1)); NEXT; }
  case 0x36: case 0x37: if((r1|r2)&11) NO; NEED(fadd(r1,open(f[r1/2],f[r1/2+1],28),open(f[r2/2],f[r2/2+1],28),op==0x37,28,true,false)); NEXT;
  case 0x27: case 0x67: { if(r1&11) NO; u64 v; if(op==0x27) { if(r2&9) NO; v=f[r2/2]; } else { u8 b[8]; NEED(fetch(ea,8,b)); v=get8(b); } NEED(fmul(r1,open(f[r1/2],0,14),open(v,0,14),14,28)); NEXT; }
  case 0x29: case 0x2A: case 0x2B: case 0x2C: case 0x2D: case 0x2E: case 0x2F: case 0x39: case 0x3A: case 0x3B: case 0x3C: case 0x3D: case 0x3E: case 0x3F:
  case 0x69: case 0x6A: case 0x6B: case 0x6C: case 0x6D: case 0x6E: case 0x6F: case 0x79: case 0x7A: case 0x7B: case 0x7C: case 0x7D: case 0x7E: case 0x7F: {
    if(r1&9) NO; int n=op&16?6:14; u64 v; if(op<64) { if(r2&9) NO; v=f[r2/2]; } else if(n==14) { u8 b[8]; NEED(fetch(ea,8,b)); v=get8(b); } else { NEED(word(ea,w)); v=(u64)w<<32; }
    Hex a=open(f[r1/2],0,n), b=open(v,0,n);
    switch(op&15) { case 9: NEED(fadd(r1,a,b,true,n,true,true)); break; case 10: case 11: NEED(fadd(r1,a,b,op&1,n,true,false)); break;
      case 12: NEED(fmul(r1,a,b,n,14)); break; case 13: NEED(fdiv(r1,a,b,n)); break; default: NEED(fadd(r1,a,b,op&1,n,false,false)); }
    NEXT; }
  /* control: only what brings no interruption by itself */
  case 0x04: cc=(r[r1]>>28)&3; pm=(r[r1]>>24)&15; NEXT;
  case 0x44: { if(ea&1) NO; u8 b[6]; if(!fetch(ea,6,b)) { NEED(fetch(ea,2,b)); if(b[0]>=0x40) NO; } if(b[0]==0x44) NO; if(r1) b[1]|=(u8)r[r1]; return one(b,true); }
  case 0xBA: { if(ea&3) NO; u8 *q=R(ea); NEED(q); w=get4(q); if(w!=r[r1]) { r[r1]=w; cc=1; NEXT; } u8 *p=W(ea); NEED(p); put4(p,r[r2]); wrote(p); cc=0; NEXT; }
  case 0xBB: { if((ea&7)||((r1|r2)&1)) NO; u8 *q=R(ea); NEED(q); u32 y=get4(q+4); w=get4(q); if(w!=r[r1]||y!=r[r1+1]) { r[r1]=w; r[r1+1]=y; cc=1; NEXT; }
    u8 *p=W(ea); NEED(p); put4(p,r[r2]); put4(p+4,r[r2+1]); wrote(p); cc=0; NEXT; }
  case 0x0A: { u8 b[8], *p, *q; u32 code=s[1]; q=m+absolute(96); if(!goodPsw(q)) NO; memcpy(b,q,8);
    if(ecm) { p=m+absolute(136); p[0]=0; p[1]=(u8)il; p[2]=0; p[3]=(u8)code; }
    p=m+absolute(32); pswBytes(p,code,nia,il/2); wrote(p); takePsw(b); return true; }
  case 0x82: { if((amwp&1)||(ea&7)) NO; u8 *q=R(ea); NEED(q); if(!goodPsw(q)) NO; u8 b[8]; memcpy(b,q,8); takePsw(b); return true; }
  case 0x80: { if(amwp&1) NO; u8 *q=R(ea); NEED(q); NEED(newMask(*q)); NEXT; }
  case 0xAC: case 0xAD: { if(amwp&1) NO; w=op==0xAC?smask&s[1]:smask|s[1]; if(w!=smask&&ecm&&(w&0xB8)) NO; u8 *p=W(ea); NEED(p); *p=(u8)smask; wrote(p); if(w!=smask) newMask(w); NEXT; }
  case 0xB6: { if((amwp&1)||(ea&3)) NO; u32 n=((r2-r1)&15)+1; u8 b[64]; for(u32 i=0;i<n;i++) put4(b+4*i,c[(r1+i)&15]); NEED(store(ea,b,n*4)); NEXT; }
  case 0xB7: { if((amwp&1)||(ea&3)) NO; u32 n=((r2-r1)&15)+1; u8 b[64]; NEED(fetch(ea,n*4,b)); for(u32 i=0;i<n;i++) c[(r1+i)&15]=get4(b+4*i); newC=true; context(); stop=ic; NEXT; }
  case 0x09: { if((amwp&1)||(r[r2]&15)) NO; w=keys[absolute(r[r2])>>11]; if(!ecm) w&=0xF8; r[r1]=(r[r1]&~255u)|w; NEXT; }
  case 0xB1: { if(amwp&1) NO; if(r2) ea=(ea+r[r2])&A24; u32 keep=dat,a; dat=1; bool ok=real(ea,a); dat=keep; if(!ok) NO; r[r1]=a; cc=0; NEXT; }
  case 0xB2: if(ex) NO; if(s[1]==0x22) { r[s[3]&15]=(cc<<4|pm)<<24|(r[s[3]&15]&A24); NEXT; } if(s[1]!=5&&(amwp&1)) NO;
    if(s[1]==0x0A) { pkey=(ea>>4)&15; context(); NEXT; } if(s[1]==0x0B) { r[2]=(r[2]&~255u)|pkey<<4; NEXT; }
    if(s[1]==0x13) { u32 q=absolute(ea)>>11, k=keys[q]; newKey(q,(k&0xF8)|(k&2)); cc=(k>>1)&3; NEXT; }
    if(s[1]==0x05||s[1]==0x09) { u8 b[8]; s128 n=((s128)(ic+skew-(s[1]==9?ctmrIc:0))*4096)/10; put8(b,(u64)(s[1]==5?todbase+n:(s128)ctmr-n)); NEED(store(ea,b,8)); if(s[1]==5) cc=0; NEXT; } NO;
  case 0x08: { if((amwp&1)||(r[r2]&15)) NO; newKey(absolute(r[r2])>>11,r[r1]&0xFE); NEXT; }
  case 0xAF: if(s[1]>15||((c[8]>>(15-s[1]))&1)) NO; NEXT;
  }
  NO;
}

/* the moment to look for interruptions has come: S370Cpu~event, as long as there is none. true: go on, stop is the next moment */
bool Machine::nothingDue() {
  s64 now=ic+skew, next=itIc<due?itIc:due;
  if(!calm||now>=next||(amwp&2)) return false;
  if(smask&1) {
    if((ext&4)||((ext&1)&&((c[0]>>7)&1))||((ext&2)&&((c[0]>>6)&1))) return false;
    if((c[0]>>11)&1) { s128 tod=todbase+(s128)now*4096/10; if(tod>ckc) return false; if(ckc!=(s128)UINT64_MAX) { s128 t=now+(ckc-tod)*10/4096+1; if(t<next) next=(s64)t; } }
    if((c[0]>>10)&1) { s128 t=(s128)ctmr-(s128)(now-ctmrIc)*4096/10; if(t<0) return false; t=now+t*10/4096+1; if(t<next) next=(s64)t; }
  }
  stop=next-skew; if(stop>limit) stop=limit; if(stop<=ic) stop=ic+1; return true;
}
void Machine::run() {
  u8 b[6]; const u8 *code;
  for(;;) {
    if(ic>=stop) { if(ic>=limit||!nothingDue()) return; }
    if(ia&1) return;
    u32 at=ia>>11, o=ia&2047; const u8 *s; code=lr[at].gen==gen?lr[at].at:fillR(at); if(!code) return;
    s=code+o;
    if(o>2042) { u32 n=*s<64?2:*s<192?4:6; if(o+n>2048) { if(!fetch(ia,n,b)) return; s=b; } }
    ic++; if(!one(s,false)) { ic--; return; }
  }
}

static s128 number(const char *&p) { while(*p==' ') p++; bool g=*p=='-'; if(g) p++; s128 v=0; while(*p>='0'&&*p<='9') v=v*10+(*p++-'0'); return g?-v:v; }

/* S370Block(storage, keys, known, registers, scalars): all of them but the last are buffers that both sides use.
 * registers: 16 general, 16 control, 4 floating. scalars, in this order: machine; what the buffer of registers brings (0 nothing: they are still here; 1 general; 2 all;
 * -1 only give them back); instruction address, count, stop, limit, condition code, program mask, key, AMWP, system mask, EC, translation, prefix, epoch of the
 * lookasides, skew, base of the clock, processor timer and the count it was set at, clock comparator, next interval timer, no channel waits, external interruptions that wait (1 interval timer, 2 key, 4 another), next due of the channels.
 * The answer: address, count, stop, condition code, program mask, key, AMWP, system mask, EC, translation, 1 when the registers are given back, 1 when also the
 * control and floating point registers are | blocks written that ooRexx has decoded instructions of | blocks with a new key that ooRexx has looked up */
static std::map<s64,Machine*> machines;
RexxRoutine5(RexxObjectPtr, S370Block, RexxMutableBufferObject, mem, RexxMutableBufferObject, keys, RexxMutableBufferObject, known, RexxMutableBufferObject, regs, CSTRING, line) {
  const char *p=line; s64 id=(s64)number(p); s32 brings=(s32)number(p); Machine *&slot=machines[id]; if(!slot) { slot=(Machine*)new Machine(); slot->gen=1; slot->seenEpoch=-1; }
  Machine &q=*slot; u8 *g=(u8*)context->MutableBufferData(regs);
  if(brings>0) for(int i=0;i<16;i++) q.r[i]=Machine::get4(g+4*i);
  if(brings>1) { for(int i=0;i<16;i++) q.c[i]=Machine::get4(g+64+4*i); for(int i=0;i<4;i++) q.f[i]=Machine::get8(g+128+8*i); q.newC=q.newF=false; }
  bool give=brings<0;
  if(!give) {
    q.m=(u8*)context->MutableBufferData(mem); q.keys=(u8*)context->MutableBufferData(keys); q.known=(u8*)context->MutableBufferData(known); q.callNo++; q.dirty.clear(); q.fresh.clear();
    q.ia=(u32)number(p)&A24; q.ic=number(p); q.stop=number(p); q.limit=number(p); q.cc=(u32)number(p); q.pm=(u32)number(p); q.pkey=(u32)number(p); q.amwp=(u32)number(p); q.smask=(u32)number(p); q.ecm=(u32)number(p); q.dat=(u32)number(p); q.prefix=(u32)number(p);
    s64 epoch=number(p); q.skew=number(p); q.todbase=number(p); q.ctmr=number(p); q.ctmrIc=number(p); q.ckc=number(p); q.itIc=number(p); q.calm=number(p)!=0; q.ext=(u32)number(p); q.due=number(p);
    if(epoch!=q.seenEpoch) { q.gen++; q.seenEpoch=epoch; }
    q.context(); q.run(); give=q.ic>=q.limit||q.ic<q.stop;
  }
  bool rest=give?(q.newC||q.newF):q.newC;
  if(give) for(int i=0;i<16;i++) Machine::put4(g+4*i,q.r[i]);
  if(rest) { for(int i=0;i<16;i++) Machine::put4(g+64+4*i,q.c[i]); for(int i=0;i<4;i++) Machine::put8(g+128+8*i,q.f[i]); q.newC=false; if(give) q.newF=false; }
  if(brings<0) return (RexxObjectPtr)context->String(rest?"1":"0");
  char o[200]; snprintf(o,sizeof o,"%u %lld %lld %u %u %u %u %u %u %u %d %d|",q.ia,(long long)q.ic,(long long)q.stop,q.cc,q.pm,q.pkey,q.amwp,q.smask,q.ecm,q.dat,give,rest);
  std::string a(o); a+=q.dirty; a+="|"; a+=q.fresh; return (RexxObjectPtr)context->String(a.data(),a.size());
}
RexxRoutineEntry block_routines[]={ REXX_TYPED_ROUTINE(S370Block,S370Block), REXX_LAST_ROUTINE() };
RexxPackageEntry s370block_package_entry={ STANDARD_PACKAGE_HEADER REXX_INTERPRETER_4_2_0, "S370Block", "1.0", NULL, NULL, block_routines, NULL };
OOREXX_GET_PACKAGE(s370block);

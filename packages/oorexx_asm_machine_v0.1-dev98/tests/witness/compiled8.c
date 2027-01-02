/* compiled8.c - the 16-bit sister of compiled.c, for the compilers of the 8-bit chips.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
typedef unsigned short u16; typedef unsigned char u8; typedef short s16;
static u16 seed; static s16 a[16]; static u8 t[24], m[100];
static u16 rnd(void){ seed^=(u16)(seed<<7); seed^=(u16)(seed>>9); seed^=(u16)(seed<<8); return seed; }
static u16 crc(u8*p,u8 n){ u16 c=0xFFFF; u8 k; while(n--){ c^=(u16)((u16)*p++<<8); for(k=0;k<8;k++) c=(c&0x8000)?(u16)((u16)(c<<1)^0x1021):(u16)(c<<1);} return c; }
static u16 gcd(u16 x,u16 y){ u16 z; while(y){ z=x%y; x=y; y=z; } return x; }
u16 entry(void){ u8 i,j,c=0; s16 v; u16 h=0; seed=0x1234;
  for(i=0;i<16;i++) a[i]=(s16)(rnd()%2001)-1000;
  for(i=1;i<16;i++){ v=a[i]; j=i; while(j>0&&a[j-1]>v){ a[j]=a[j-1]; j--; } a[j]=v; }
  for(i=0;i<16;i++) h=(u16)(h*31u+(u16)(a[i]/7)+(u16)(a[i]%5));
  for(i=0;i<24;i++) t[i]=(u8)(rnd()>>(i&7));
  h^=crc(t,24);
  for(i=0;i<100;i++) m[i]=1;
  for(i=2;i<100;i++) if(m[i]){ c++; for(j=i;(u8)(j+i)<100;){ j=(u8)(j+i); m[j]=0; } }
  h=(u16)(h*3u+c); h^=gcd(46200u,32340u);
  return h; }
#ifdef NATIVE
#include <stdio.h>
int main(void){ printf("%u\n",entry()); return 0; }
#endif

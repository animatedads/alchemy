/* float_compare.c - compares, casts to int and long, and signs in a loop: the program the short way for these was measured with.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * zig cc -target powerpc64-linux-musl -mcpu=ppc64 -O1 -static; it prints 1775311 0 0.410426, on x86-64 and on the chip. */
#include <stdio.h>
int main(void){ double x=0.37, s=0; long n=0; int k=0;
  for(int i=0;i<3000;i++){ x=x*3.7*(1.0-x); int b=(int)(x*1000.0); long c=(long)(x*1e9); if(x>0.5) n+=b; else if(x<0.1) k++; s+= -x; if(s<0) s=-s*0.5; n+=c&7; }
  printf("%ld %d %.6f\n",n,k,s); return 0; }

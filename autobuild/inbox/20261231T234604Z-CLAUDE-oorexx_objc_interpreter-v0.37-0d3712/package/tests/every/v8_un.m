#import <Foundation/Foundation.h>
typedef union{ float f; uint32_t u; struct{ uint16_t lo,hi; } h; uint8_t b[4]; } bits;
int main(){ bits b={.f=1.5f}; printf("%d %d %d\n",b.h.lo,b.h.hi,b.b[2]); bits c; c.u=0x01020304; printf("%x %x %x\n",c.h.lo,c.h.hi,c.b[3]); c.h.hi=0xbeef; printf("%x\n",c.u); bits d=c; printf("%x %x %x\n",d.u,d.h.hi,d.h.lo); union{ struct{ int x,y; } p; long long l; } q; q.l=0x0000000200000001LL; printf("%d %d\n",q.p.x,q.p.y); return 0; }

#import <Foundation/Foundation.h>
typedef struct{ unsigned r:5,g:6,b:5; } RGB; typedef struct{ signed s:4; unsigned u:4; BOOL f:1; } Mix;
int main(){ @autoreleasepool{ RGB c={31,63,0}; c.b--; printf("%u %u %u %zu\n",c.r,c.g,c.b,sizeof c); Mix m={-8,15,YES}; m.u+=2; printf("%d %u %d\n",m.s,m.u,m.f); m.s=7; m.s++; printf("%d %d\n",m.s,m.u-5); RGB*p=&c; p->g>>=2; Mix a[2]={{1,2,0},m}; printf("%d %d %d\n",p->g,a[1].u,a[0].s); } return 0; }

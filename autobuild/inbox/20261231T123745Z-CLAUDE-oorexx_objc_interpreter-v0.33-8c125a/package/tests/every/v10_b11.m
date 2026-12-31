#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>
#include <string.h>
#include <math.h>
@interface Sim:NSObject @property(copy) void(^tick)(int); @end @implementation Sim -(void)run:(int)n{ for(int i=0;i<n;i++) if(self.tick) self.tick(i); } @end
int main(int argc,char**argv){ @autoreleasepool{ char g[3][4]; memset(g,'.',sizeof g); g[1][2]='#'; for(int r=0;r<3;r++){ for(int c=0;c<4;c++) putchar(g[r][c]); putchar('\n'); } int cur[5]={0,1,1,1,0},nxt[5]; Sim*s=[Sim new]; int*pc=cur,*pn=nxt; __block int alive=0; s.tick=^(int t){ alive+=t; }; for(int t=0;t<3;t++){ for(int i=0;i<5;i++){ int l=i?pc[i-1]:0,r=i<4?pc[i+1]:0; pn[i]=l^r; } int*x=pc; pc=pn; pn=x; } for(int i=0;i<5;i++) printf("%d",pc[i]); puts(""); [s run:4]; printf("%d %d\n",alive,argc>0); long long f=1; for(int i=2;i<=20;i++) f*=i; printf("%lld %llu\n",f,(unsigned long long)f*2); unsigned u=1u<<31; printf("%u %d %x\n",u,(int)(u>>31),~0u); printf("%5.2f|%-5d|%05d|%+d|%e|%c|%%|%s\n",3.14159,42,42,42,12345.678,'z',"s"); } return 0; }

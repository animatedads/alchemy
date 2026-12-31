#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>
#include <string.h>
#include <math.h>
struct P{ float x,y; }; typedef struct P P; typedef struct{ P a,b; char tag[8]; } Seg; static P mid(Seg s){ return (P){(s.a.x+s.b.x)/2,(s.a.y+s.b.y)/2}; } static void scale(P*p,int n,float k){ while(n--){ p->x*=k; (p++)->y*=k; } }
int main(){ Seg s={.a={1,2},.b={3,8},.tag="ab"}; P m=mid(s); printf("%.1f %.1f %s %zu %zu\n",m.x,m.y,s.tag,sizeof(Seg),sizeof(P)); P v[3]={{1,1},{2,2}}; scale(v,3,2.5f); for(int i=0;i<3;i++) printf("%g,%g ",v[i].x,v[i].y); puts(""); @autoreleasepool{ NSValue*z=[NSValue valueWithBytes:&m objCType:@encode(P)]; P w; [z getValue:&w]; printf("%d\n",w.x==m.x); NSArray*r=@[[NSValue valueWithRange:NSMakeRange(2,3)],[NSValue valueWithPoint:NSMakePoint(1.5,2)]]; NSRange g=[r[0] rangeValue]; printf("%lu %lu %g\n",(unsigned long)g.location,(unsigned long)NSMaxRange(g),[r[1] pointValue].x); NSRect q=NSMakeRect(0,0,10,5); printf("%g %d\n",NSWidth(q)*NSHeight(q),NSPointInRect(NSMakePoint(3,3),q)); } char*w=strdup("x=1;y=22"); for(char*t=strtok(w,";");t;t=strtok(NULL,";")){ char k; int n; if(sscanf(t,"%c=%d",&k,&n)==2) printf("%c%d ",k,n*2); } free(w); puts(""); return 0; }

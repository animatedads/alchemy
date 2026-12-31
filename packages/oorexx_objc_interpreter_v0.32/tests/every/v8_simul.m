#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
typedef struct{ double x,y,vx,vy; } Body;
static void step(Body*b,int n,double dt){ for(int i=0;i<n;i++){ double ax=0,ay=0; for(int j=0;j<n;j++) if(i!=j){ double dx=b[j].x-b[i].x,dy=b[j].y-b[i].y,r2=dx*dx+dy*dy+0.01; double inv=1/(r2*sqrt(r2)); ax+=dx*inv; ay+=dy*inv; } b[i].vx+=ax*dt; b[i].vy+=ay*dt; } for(Body*p=b;p<b+n;p++){ p->x+=p->vx*dt; p->y+=p->vy*dt; } }
int main(){ Body b[3]={{0,0},{1,0,.vy=0.5},{.x=0,.y=2,.vx=-0.7}}; for(int i=0;i<10;i++) step(b,3,0.05); for(int i=0;i<3;i++) printf("%.10f %.10f\n",b[i].x,b[i].y); unsigned s=12345; for(int i=0;i<3;i++){ s=s*1103515245u+12345u; printf("%u ",(s>>16)&0x7fff); } puts(""); srand(1); int64_t big=INT64_MAX; uint32_t h=2166136261u; for(const char*c="hash";*c;c++){ h^=(uint8_t)*c; h*=16777619u; } printf("%lld %08x\n",(long long)big,h); return 0; }

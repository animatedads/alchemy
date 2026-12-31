#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
static void swap(void*a,void*b,size_t n){ unsigned char t[16],*x=a,*y=b; memcpy(t,x,n); memcpy(x,y,n); memcpy(y,t,n); }
static void fill(int(*g)[3],int r){ for(int i=0;i<r;i++) for(int j=0;j<3;j++) g[i][j]=i*3+j; }
int main(){ int a=1,b=2; swap(&a,&b,sizeof a); printf("%d %d\n",a,b); int g[2][3]; fill(g,2); int*p=&g[0][0]; printf("%d %d %ld\n",*(p+2),g[1][2],(long)(&g[0][2]-p)); int(*gp)[3]=g; gp++; printf("%d %zu\n",(*gp)[1],sizeof *gp); char w[3][5]={"ab","cde","f"}; char*q[3]; for(int i=0;i<3;i++) q[i]=w[i]; char**r=q; printf("%s %c %zu\n",*++r,(*r)[1],sizeof w); const int k=5; const int*c=&k; printf("%d\n",*c); union{ int i; char c[4]; }u; u.i=0x41424344; printf("%c%c\n",u.c[0],u.c[3]); u.c[1]=65; printf("%x\n",u.i); union{ double d; struct{ uint32_t lo,hi; } w; uint8_t b[8]; }z; z.d=-2; printf("%x %x %d\n",z.w.hi,z.w.lo,z.b[7]); void*v=&a; printf("%d\n",*(int*)v); return 0; }

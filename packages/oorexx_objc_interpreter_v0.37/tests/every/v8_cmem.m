#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <ctype.h>
#include <math.h>
typedef struct node{ int v; struct node*next; } node; typedef union{ float f; uint32_t u; struct{ uint16_t lo,hi; } h; } bits;
static node*push(node*h,int v){ node*n=malloc(sizeof *n); *n=(node){.v=v,.next=h}; return n; } static node*rev(node*h){ node*p=NULL; while(h){ node*t=h->next; h->next=p; p=h; h=t; } return p; }
static int cmp(const void*a,const void*b){ int x=*(const int*)a,y=*(const int*)b; return (x>y)-(x<y); }
int main(){ @autoreleasepool{ node*h=NULL; for(int i=0;i<5;i++) h=push(h,i*i); h=rev(h); for(node*n=h;n;n=n->next) printf("%d ",n->v); while(h){ node*t=h->next; free(h); h=t; } bits b={.f=1.5f}; printf("%08x %04x\n",b.u,b.h.hi); int a[]={5,2,9,1}; qsort(a,4,sizeof a[0],cmp); int k=9,*q=bsearch(&k,a,4,sizeof(int),cmp); printf("%d%d%d%d %td\n",a[0],a[1],a[2],a[3],q-a); char buf[32]; snprintf(buf,sizeof buf,"%05d|%-5s|%+.2f",42,"ab",3.14159); char*sv,*w=strtok_r(buf,"|",&sv); while(w){ printf("<%s>",w); w=strtok_r(NULL,"|",&sv); } puts(""); uint8_t*m=calloc(4,1); m[1]=0xab; uint32_t x; memcpy(&x,m,4); printf("%u\n",x); m=realloc(m,8); memset(m+4,1,4); printf("%d\n",m[7]); free(m); printf("%s\n",strrchr("a/b/c",'/')+1); } return 0; }

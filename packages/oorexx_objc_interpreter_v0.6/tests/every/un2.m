#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
union V { int i; float f; char b[8]; struct { short a, c; } s; }; union V v; v.f=1.5f; printf("%.1f %lu\n",v.f,sizeof(v)); v.b[0]=65; v.b[1]=0; printf("%s\n",v.b); v.s.a=3; printf("%d\n",v.s.a); typedef struct { int tag; union { int n; double d; } u; } Val; Val a[2]; a[0].tag=0; a[0].u.n=4; a[1].tag=1; a[1].u.d=2.5; for(int i=0;i<2;i++) if(a[i].tag==0) printf("%d\n",a[i].u.n); else printf("%.1f\n",a[i].u.d); printf("%lu\n",sizeof(Val));
} return 0; }

#import <Foundation/Foundation.h>
#include <string.h>
#include <stddef.h>
#define N 8
static int q[N],cnt; static bool ok(int r,int c){ for(int i=0;i<r;i++) if(q[i]==c||abs(q[i]-c)==r-i) return false; return true; } static void place(int r){ if(r==N){ cnt++; return; } for(int c=0;c<5&&cnt<4;c++) if(ok(r,c)){ q[r]=c; place(r+1); } }
struct mat{ double a[2][2]; }; static struct mat mul(struct mat x,struct mat y){ struct mat r={{{0}}}; for(int i=0;i<2;i++) for(int j=0;j<2;j++) for(int k=0;k<2;k++) r.a[i][j]+=x.a[i][k]*y.a[k][j]; return r; }
int main(){ place(0); printf("%d\n",cnt); struct mat f={{{1,1},{1,0}}},r={{{1,0},{0,1}}}; for(int n=10;n;n>>=1){ if(n&1) r=mul(r,f); f=mul(f,f); } printf("%.0f\n",r.a[0][1]); unsigned h=5381; for(const char*s="hash me";*s;) h=h*33^(unsigned char)*s++; printf("%u\n",h); char s[]="reverse"; for(char*a=s,*b=s+strlen(s)-1;a<b;){ char t=*a; *a++=*b; *b--=t; } puts(s); int x=0; do{ if(x==3) goto out; x++; }while(1); out: printf("%d %s\n",x,x>2?"yes":"no"); printf("%lu %d\n",sizeof(struct{char c; double d; int i;}),(int)offsetof(struct mat,a)); return 0; }

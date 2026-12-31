#import <Foundation/Foundation.h>
static void qs(int*a,int l,int h){ if(l>=h) return; int p=a[(l+h)/2],i=l,j=h; while(i<=j){ while(a[i]<p) i++; while(a[j]>p) j--; if(i<=j){ int t=a[i]; a[i]=a[j]; a[j]=t; i++; j--; } } qs(a,l,j); qs(a,i,h); }
static int ack(int m,int n){ return m==0?n+1:n==0?ack(m-1,1):ack(m-1,ack(m,n-1)); }
static NSNumber*fib(int n,NSMutableDictionary*c){ if(n<2) return @(n); if(c[@(n)]) return c[@(n)]; c[@(n)]=@([fib(n-1,c) longLongValue]+[fib(n-2,c) longLongValue]); return c[@(n)]; }
static int depth(int n){ @try{ if(n==0) [NSException raise:@"bottom" format:@"x"]; return depth(n-1); } @finally{ if(n==100) puts("unwound"); } return 0; }
int main(){ @autoreleasepool{ int a[60]; for(int i=0;i<60;i++) a[i]=(i*37)%61; qs(a,0,59); int ok=1; for(int i=1;i<60;i++) ok&=a[i-1]<=a[i]; printf("%d %d %lld\n",ok,ack(2,6),[fib(80,[NSMutableDictionary new]) longLongValue]); @try{ depth(100); }@catch(NSException*e){ puts(e.name.UTF8String); } } return 0; }

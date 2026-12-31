#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#include <math.h>
int main(){ @autoreleasepool{ double v[]={0,1,-1,0.1,1e21,1.0/3,123456789.125,1e-7,NAN,INFINITY,-0.0}; for(int i=0;i<11;i++){ if(isnan(v[i])) continue; printf("%s ",[NSString stringWithFormat:@"%g|%.3f|%e",v[i],v[i],v[i]].UTF8String); } puts(""); float f=16777217; printf("%.1f %d\n",f,(int)(0.1f*3==0.3f)); printf("%.17g %.17g\n",0.1+0.2,1e16+1); printf("%d %d\n",(int)3.99,(int)-3.99); unsigned char c=250; c+=10; printf("%d\n",c); int i=7; i/=2; i%=2; i<<=4; i|=3; i^=1; i&=~2; printf("%d\n",i); long long L=1LL<<40; printf("%lld %llx\n",L,L-1); printf("%d %d\n",-7/2,-7%3); printf("%.3f %.3f %.3f\n",floor(-2.5),round(-2.5),fmod(-7,3)); } return 0; }

#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
int main(){ double z=0; double a=1/z,b=-1/z,c=z/z,d=-0.0; printf("%f %f %g\n",a,b,d); printf("%d %d %d %d\n",a>1e308,c==c,isnan(c)!=0,d==0); printf("%g %g %g\n",a+1,a-a!=a-a?1.0:0.0,1/a); printf("%g %g\n",fmax(NAN,2),sqrt(-1)!=sqrt(-1)?5.0:6.0); double m=INFINITY; for(int i=0;i<3;i++) m=MIN(m,(double)(5-i)); printf("%g %d %g\n",m,isinf(HUGE_VAL)!=0,-0.0+0.0); printf("%.1f %.0f\n",DBL_MAX/DBL_MAX,log(0)<0?1.0:0.0); return 0; }

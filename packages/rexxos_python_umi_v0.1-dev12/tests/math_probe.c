/* Differential witness for native-compiled musl source and host math.
 * Round-to-nearest profile; no claim of errno/fenv equivalence to glibc. */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <float.h>
#include <inttypes.h>
#include <stdlib.h>
typedef union{double d;uint64_t u;} D;
static uint64_t rng=UINT64_C(0x9bac3de84ef26233);
static uint64_t rand64(void){rng^=rng<<13;rng^=rng>>7;rng^=rng<<17;return rng;}
static double raw(void){return ((D){.u=rand64()}).d;}
static double scaled(void){return ((double)(rand64()>>11)*0x1p-53)*2.0-1.0;}
static uint64_t ord(double x){uint64_t a=((D){.d=x}).u;return a>>63?~a:a|UINT64_C(0x8000000000000000);}
static uint64_t max_ulp;
static unsigned long total;
static int cmp(const char*n,double x,double y,double a,double b,unsigned tolerance){
 total++;
 if(isnan(a)&&isnan(b))return 1;
 if(a==b&&(!a?signbit(a)==signbit(b):1))return 1;
 if(isfinite(a)&&isfinite(b)){
  uint64_t u=ord(a),v=ord(b),dist=u>v?u-v:v-u;
  if(dist<=tolerance){if(dist>max_ulp)max_ulp=dist;return 1;}
 }
 fprintf(stderr,"%s(%a,%a): ref=%a native=%a\n",n,x,y,a,b);return 0;
}
#define UNARY(X) extern double umi_##X(double);
UNARY(acos) UNARY(acosh) UNARY(asin) UNARY(asinh) UNARY(atan) UNARY(atanh) UNARY(cbrt) UNARY(cos) UNARY(cosh) UNARY(erf) UNARY(erfc) UNARY(exp) UNARY(exp2) UNARY(expm1) UNARY(fabs) UNARY(log) UNARY(log10) UNARY(log1p) UNARY(log2) UNARY(sin) UNARY(sinh) UNARY(sqrt) UNARY(tan) UNARY(tanh)
#define BINARY(X) extern double umi_##X(double,double);
BINARY(atan2) BINARY(fmod) BINARY(hypot) BINARY(nextafter) BINARY(pow)
extern double umi_fma(double,double,double);extern double umi_ldexp(double,int);
#define U(X,A,T) do{double ax_=(A);if(!cmp(#X,ax_,0,X(ax_),umi_##X(ax_),T))return 1;}while(0)
#define B(X,A,B,T) do{double ax_=(A),by_=(B);if(!cmp(#X,ax_,by_,X(ax_,by_),umi_##X(ax_,by_),T))return 1;}while(0)
int main(void){
 for(unsigned i=0;i<20000;i++){
  double x=raw(),y=raw(),z=raw(),s=scaled();
  U(acos,s,4);U(asin,s,4);U(atan,x,4);U(atanh,s,4);U(acosh,1+fabs(x),4);U(asinh,x,4);U(cbrt,x,5);
  U(sin,x,4);U(cos,x,4);U(tan,x,4);U(sinh,s*715,4);U(cosh,s*715,4);U(tanh,x,4);
  U(erf,s*30,4);U(erfc,s*30,5);U(exp,s*750,4);U(exp2,s*1100,4);U(expm1,s*750,4);
  U(fabs,x,0);U(sqrt,fabs(x),0);U(log,fabs(x),4);U(log2,fabs(x),4);U(log10,fabs(x),4);U(log1p,s,4);
  B(atan2,x,y,4);B(fmod,x,y,0);B(hypot,x,y,4);B(nextafter,x,y,0);B(pow,fabs(s)*20,scaled()*100,4);
  if(!cmp("fma",x,y,fma(x,y,z),umi_fma(x,y,z),0))return 1;
  int e=(int)(rand64()%2201)-1100;if(!cmp("ldexp",x,e,ldexp(x,e),umi_ldexp(x,e),0))return 1;
 }
 printf("PASS %lu comparisons; max observed ULP difference %" PRIu64 "\n",total,max_ulp);return 0;
}

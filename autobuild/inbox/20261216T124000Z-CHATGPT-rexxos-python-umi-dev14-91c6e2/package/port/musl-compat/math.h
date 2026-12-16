#ifndef PYUMI_LIBM_MATH_H
#define PYUMI_LIBM_MATH_H
#include <float.h>
#if FLT_EVAL_METHOD != 0
#error Requires x86-64 SSE binary32/binary64 evaluation
#endif
typedef float float_t;
typedef double double_t;
#define INFINITY (__builtin_inff())
#define NAN (__builtin_nanf(""))
#define isfinite(x) __builtin_isfinite(x)
#define isnan(x) __builtin_isnan(x)
#define isinf(x) __builtin_isinf(x)
#define signbit(x) __builtin_signbit(x)
#define fpclassify(x) __builtin_fpclassify(0,1,2,3,4,(x))
#define FP_NAN 0
#define FP_INFINITE 1
#define FP_ZERO 2
#define FP_SUBNORMAL 3
#define FP_NORMAL 4
double acos(double);double acosh(double);double asin(double);double asinh(double);double atan(double);double atanh(double);double atan2(double,double);
double cbrt(double);double cos(double);double cosh(double);double erf(double);double erfc(double);double exp(double);double exp2(double);double expm1(double);
double fabs(double);double fma(double,double,double);double fmod(double,double);double hypot(double,double);double ldexp(double,int);double scalbn(double,int);
double log(double);double log10(double);double log1p(double);double log2(double);double nextafter(double,double);double pow(double,double);
double sin(double);double sinh(double);double sqrt(double);double tan(double);double tanh(double);
double floor(double);double ceil(double);double trunc(double);double round(double);double copysign(double,double);
#endif

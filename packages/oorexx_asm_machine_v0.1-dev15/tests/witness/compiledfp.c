/* compiledfp.c - floating point and vector code from a compiler, run by the processor and by the emulator.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
typedef unsigned int u32; typedef unsigned long long u64;
static double sine(double x){double t=x,s=x;for(int i=1;i<12;i++){t*=-x*x/((2*i)*(2*i+1));s+=t;}return s;}
static double root(double a){double x=a;for(int i=0;i<40;i++)x=0.5*(x+a/x);return x;}
static float dot(const float*a,const float*b,int n){float s=0;for(int i=0;i<n;i++)s+=a[i]*b[i];return s;}
static void solve(double m[4][5]){for(int c=0;c<4;c++){int p=c;for(int r=c+1;r<4;r++)if((m[r][c]<0?-m[r][c]:m[r][c])>(m[p][c]<0?-m[p][c]:m[p][c]))p=r;for(int k=0;k<5;k++){double t=m[c][k];m[c][k]=m[p][k];m[p][k]=t;}for(int r=0;r<4;r++)if(r!=c){double f=m[r][c]/m[c][c];for(int k=c;k<5;k++)m[r][k]-=f*m[c][k];}}for(int r=0;r<4;r++)m[r][4]/=m[r][r];}
static u32 mix(u32 h,const void*p,int n){const unsigned char*b=p;while(n--)h=(h^*b++)*16777619u;return h;}
int entry(void){
  volatile int seed=7; u32 h=2166136261u; float a[37],b[37]; int v[50]; unsigned char t[64]; short w[33];
  double m[4][5]; int s=seed;
  for(int i=0;i<37;i++){a[i]=(float)(i*s%11)/3.0f-1.5f;b[i]=(float)(i*i%7)*0.25f;}
  double x=dot(a,b,37); h=mix(h,&x,8);
  for(int i=0;i<6;i++){double y=sine(0.3*i*s/7)+root(2.0+i);h=mix(h,&y,8);}
  for(int r=0;r<4;r++)for(int c=0;c<5;c++)m[r][c]=((r*3+c*c*s)%9)-3.25+(r==c)*5;
  solve(m); for(int r=0;r<4;r++)h=mix(h,&m[r][4],8);
  int sum=0,top=-1000; for(int i=0;i<50;i++)v[i]=(i*37%23)*s-60; for(int i=0;i<50;i++){sum+=v[i];if(v[i]>top)top=v[i];}
  for(int i=0;i<64;i++)t[i]=(unsigned char)(i*s*5); u32 z=0; for(int i=0;i<64;i++)z+=t[i];
  for(int i=0;i<33;i++)w[i]=(short)(i*1000-15000); int q=0; for(int i=0;i<33;i++)q+=w[i]*(i-9);
  u64 big=0; for(int i=0;i<50;i++)big+=(u64)(u32)v[i]*3u; float f=(float)big; long long ll=(long long)(x*1e6);
  h=mix(h,&sum,4);h=mix(h,&top,4);h=mix(h,&z,4);h=mix(h,&q,4);h=mix(h,&big,8);h=mix(h,&f,4);h=mix(h,&ll,8);
  return (int)h; }
#ifdef NATIVE
#include <stdio.h>
int main(void){printf("%d\n",entry());}
#endif

/* compiled.c - ordinary C, compiled by gcc, run by the processor and by the emulator from the same bytes.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
typedef unsigned int u32; typedef unsigned long long u64;
static u32 crc(const unsigned char*p,int n){u32 c=~0u;while(n--){c^=*p++;for(int k=0;k<8;k++)c=c&1?(c>>1)^0xEDB88320u:c>>1;}return ~c;}
static void sort(int*a,int n){for(int i=1;i<n;i++){int v=a[i],j=i-1;while(j>=0&&a[j]>v){a[j+1]=a[j];j--;}a[j+1]=v;}}
static int collatz(u64 n){int s=0;while(n!=1){n=n&1?3*n+1:n/2;s++;}return s;}
static int primes(int n){unsigned char m[256];int c=0;for(int i=0;i<n;i++)m[i]=1;for(int i=2;i<n;i++)if(m[i]){c++;for(int j=i*i;j<n;j+=i)m[j]=0;}return c;}
static u64 gcd(u64 a,u64 b){while(b){u64 t=a%b;a=b;b=t;}return a;}
static u64 rnd(u64*s){*s^=*s<<13;*s^=*s>>7;*s^=*s<<17;return *s;}
int entry(void){
  volatile u64 seed=88172645463325252ull; u64 s=seed; int a[24]; u32 h=0; unsigned char t[40];
  for(int i=0;i<24;i++)a[i]=(int)(rnd(&s)%2001)-1000;
  sort(a,24); for(int i=0;i<24;i++)h=h*31+a[i]/7+a[i]%5;
  for(int i=0;i<40;i++)t[i]=rnd(&s)>>((i&7)*8);
  h^=crc(t,40); h+=collatz(97); h=h*3+primes(200); h^=(u32)gcd(1071ull*462,462ull*1029); h+=(long long)seed/-1000003;
  return h; }
#ifdef NATIVE
#include <stdio.h>
int main(void){printf("%d\n",entry());}
#endif

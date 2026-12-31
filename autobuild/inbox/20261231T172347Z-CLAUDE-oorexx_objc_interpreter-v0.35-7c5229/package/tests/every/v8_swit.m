#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
typedef enum : uint8_t { Red=1, Green, Blue } Col; static const char*nm(Col c){ switch(c){ case Red: return "red"; case Green: return "green"; default: return "?"; } }
static int days(int m,int y){ switch(m){ case 2: return y%4==0&&(y%100||y%400==0)?29:28; case 4: case 6: case 9: case 11: return 30; } return 31; }
static unsigned gcd(unsigned a,unsigned b){ return b?gcd(b,a%b):a; }
int main(){ printf("%s %s %zu\n",nm(Green),nm(9),sizeof(Col)); printf("%d %d %d\n",days(2,2000),days(2,1900),days(9,1)); int n=0; do{ n++; if(n==2) continue; if(n>4) break; printf("%d",n);}while(1); puts(""); switch(n){ case 0 ... 3: puts("low"); break; case 4 ... 9: puts("mid"); } for(int i=0,j=10;i<j;i+=3,j--) printf("%d:%d ",i,j); puts(""); printf("%u %d\n",gcd(84,36),__builtin_popcount(255)); return 0; }

 #define FOR(i,n) for(int i=0;i<(n);++i)
#define N 9
#define STR(x) #x
#define STR2(x) STR(x)
#define ID(x) x
int main(){ FOR(i,3) std::cout<<i; std::cout<<STR2(N)<<ID(ID(4)); return 0; }

 struct S{int n; S(int k):n(k){}}; int f(S& s){return 1;} int f(const S& s){return 2;} int f(long x){return 3;}
int main(){ int x=1,y=2; std::swap(x,y); std::cout<<x<<f(x)<<f(S(3)); return 0; }

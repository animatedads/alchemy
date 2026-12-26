 struct S{int n; explicit S(int k):n(k){}}; int f(S& s){return 1;} int f(const S& s){return 2;} int f(S&& s){return 3;} int g(const S& s){return 5;} int g(S& s){return 6;}
int main(){ S s(3); const S c(4); std::cout<<f(s)<<f(c)<<f(S(1))<<g(s)<<g(c); const S& r=s; std::cout<<f(r); return 0; }

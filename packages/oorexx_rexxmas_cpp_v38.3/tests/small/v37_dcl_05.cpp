 int f(int a = 1, int b = 2){ return a * 10 + b; } std::string g(std::string s, int n = 2){ std::string r; while(n--) r += s; return r; } int base = 7; int h(int x, int y = base * 2){ return x + y; } struct S{ int m(int v = 3){ return v; } }; int k(int = 8); int k(int x){ return x; }
int main(){ std::cout<<f()<<f(5)<<f(5, 6)<<g("x")<<g("x", 3)<<h(1)<<S().m()<<S().m(4)<<k(); return 0; }

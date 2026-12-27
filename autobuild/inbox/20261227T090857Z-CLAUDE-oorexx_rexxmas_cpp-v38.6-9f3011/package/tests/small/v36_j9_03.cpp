 struct P{ int n; int m; };
int main(){ P b[2]={}; std::cout<<b[0].m; std::vector<P> v(2); std::cout<<v[1].m; std::array<P,2> c{}; std::cout<<c[1].n; return 0; }

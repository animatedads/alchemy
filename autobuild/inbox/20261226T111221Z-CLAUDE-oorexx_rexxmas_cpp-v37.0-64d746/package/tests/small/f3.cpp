struct A{ int k; }; struct P{ A a; int z; }; int main(){ auto [a,z]=P{{4},5}; std::cout<<a.k<<z; P p{{1},2}; p.a=A{9}; std::cout<<p.a.k; return 0; }

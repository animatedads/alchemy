 struct P{ int n; }; int g(const P& v,int P::*m){ return v.*m; }
int main(){ P p{4}; std::cout<<g(p,&P::n); return 0; }

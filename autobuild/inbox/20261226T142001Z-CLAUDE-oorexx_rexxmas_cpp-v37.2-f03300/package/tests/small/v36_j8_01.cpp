 struct P{ int n; }; template<class T,class M> M g(const T& v,M T::*m){ return v.*m; }
int main(){ P p{4}; std::cout<<g(p,&P::n); return 0; }

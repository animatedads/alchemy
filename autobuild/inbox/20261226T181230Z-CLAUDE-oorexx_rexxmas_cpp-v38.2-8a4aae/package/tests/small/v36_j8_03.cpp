 struct P{ int n; int f() const { return n+1; } }; template<class T> int g(const T& v,int T::*m){ return v.*m; } template<class T> int h(const T& v,int (T::*m)() const){ return (v.*m)(); }
int main(){ P p{4}; std::cout<<g(p,&P::n)<<h(p,&P::f); return 0; }

 template<class X> auto m(X x){ using T=long; return T(x); } template<class T> T md(std::vector<T> v){ return v[0]; }
int main(){ std::cout<<m(std::vector<int>{1,2}.size())<<md(std::vector<double>{2.5}); return 0; }

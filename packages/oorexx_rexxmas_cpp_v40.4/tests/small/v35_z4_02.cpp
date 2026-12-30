 template<class T> struct F{ T v; F(T x):v(x){} static T one(T x){ return x+1; } static T two(T x){ return one(one(x)); } T g(){ auto l=[&](T q){ return one(q); }; return l(4); } };
int main(){ std::cout<<F<int>::two(3)<<F<int>(1).g(); return 0; }

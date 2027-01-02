 struct F{ int v; F(int x):v(x){} static int one(int x){ return x+1; } static int two(int x){ return one(one(x)); } int g(){ auto l=[&](int q){ return one(q); }; return l(4); } };
int main(){ std::cout<<F::two(3)<<F(1).g(); return 0; }

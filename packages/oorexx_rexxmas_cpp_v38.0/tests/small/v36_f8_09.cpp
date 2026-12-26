 template<class T> int g(T&&){ return std::is_lvalue_reference_v<T>? 1:0; }
int main(){ std::cout<<g(1)<<[]{int x=2; return g(x);}()<<[]{const int x=2; return g(x);}(); return 0; }

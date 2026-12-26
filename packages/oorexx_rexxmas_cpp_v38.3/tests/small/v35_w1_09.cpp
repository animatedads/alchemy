 template<class T> auto f(T t)->decltype(t+1){ return t+1; } template<class T> auto g(T t)->std::vector<decltype(t*2)>::value_type { return t*2; }
int main(){ std::cout<<f(3)<<g(2.5); return 0; }

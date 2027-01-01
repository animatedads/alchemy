 template<class... T> int f(){ return sizeof...(T); } template<class... T> int g(){ return f<T...,int>()*10+f<T...>(); }
int main(){ std::cout<<g<int,char>(); return 0; }

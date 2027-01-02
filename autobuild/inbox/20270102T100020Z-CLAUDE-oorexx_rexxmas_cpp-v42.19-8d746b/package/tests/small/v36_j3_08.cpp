 template<class F,class... A> auto call(F&& f,A&&... a){ return std::forward<F>(f)(std::forward<A>(a)...); }
int main(){ std::cout<<call([](int x){return x*2;},4)<<call([]{return std::string("z");}); return 0; }

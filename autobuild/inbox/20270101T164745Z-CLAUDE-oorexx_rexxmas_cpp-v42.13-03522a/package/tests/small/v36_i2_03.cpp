 int f(int a,int b){ return a*10+b; } template<class F,class T,std::size_t... I> auto im(F g,T&& t,std::index_sequence<I...>){ return g(std::get<I>(std::forward<T>(t))...); } template<class F,class T> auto ap(F g,T&& t){ return im(g,std::forward<T>(t),std::make_index_sequence<std::tuple_size_v<std::decay_t<T>>>{}); }
int main(){ std::cout<<ap(f,std::make_tuple(2,3)); return 0; }

 template<class T> std::size_t n(T&& t){ return std::tuple_size_v<std::decay_t<T>>; }
int main(){ auto t=std::make_tuple(2,3); std::cout<<n(t)<<std::tuple_size_v<decltype(t)>; return 0; }

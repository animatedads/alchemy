 template<class... T> std::size_t h(T... x){ std::variant<T...> v; return v.index(); }
int main(){ std::cout<<h(1,2.5); return 0; }

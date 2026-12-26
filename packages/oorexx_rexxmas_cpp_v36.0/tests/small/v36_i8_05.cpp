 template<class... T> std::size_t h(T... x){ std::vector<std::variant<T...>> w{x...}; return w.size()*10+w[1].index(); }
int main(){ std::cout<<h(1,2.5); return 0; }

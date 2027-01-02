 template<class... T> std::tuple<T...> mk(T... x){ return {x...}; }
int main(){ std::cout<<std::get<0>(mk(1,2)); return 0; }

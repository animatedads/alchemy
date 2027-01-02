 template<class A,class F> auto mp(const std::vector<A>& p,F f)->std::vector<decltype(f(std::declval<A>()))>{ using B=decltype(f(std::declval<A>())); std::vector<B> r; for(const auto& x:p) r.push_back(f(x)); return r; }
int main(){ auto v=mp(std::vector<int>{1,2},[](int x){ return x*1.5; }); std::cout<<v[0]<<v.size(); return 0; }

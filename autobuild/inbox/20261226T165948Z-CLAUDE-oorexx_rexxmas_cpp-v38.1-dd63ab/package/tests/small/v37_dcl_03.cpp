 
int main(){ auto a = 1; auto b = 2.5; auto c = 'c'; auto d = "s"; auto e = {1, 2, 3}; auto f = std::string("x"); const auto g = a; auto& h = a; auto* p = &a; auto&& u = 5; decltype(a) i = 2; decltype((a)) j = a; decltype(auto) k = (a); j = 7; std::cout<<a<<b<<c<<d<<e.size()<<f<<g<<h<<*p<<u<<i<<k<<sizeof(d)<<std::is_same_v<decltype(e), std::initializer_list<int>>; return 0; }

 struct A{int n;}; struct B{}; using V=std::variant<A,B>;
int main(){ std::vector<V> v{A{2},B{}}; for(const V& e:v) std::cout<<e.index(); for(const V& e:std::vector<V>{A{1},B{},A{3}}) std::cout<<e.index(); std::vector<V> w; w.push_back(A{4}); w.emplace_back(B{}); std::cout<<std::get<A>(w[0]).n; return 0; }

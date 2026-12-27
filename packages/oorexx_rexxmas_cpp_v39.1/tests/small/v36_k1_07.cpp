 struct P{ int n; int m; };
int main(){ P p=P(); std::cout<<p.n; P q{}; std::cout<<q.m; std::pair<P,int> t; std::cout<<t.first.n<<t.second; std::tuple<int,P> u; std::cout<<std::get<1>(u).m<<std::get<0>(u); std::optional<P> o; o.emplace(); std::cout<<o->n; return 0; }

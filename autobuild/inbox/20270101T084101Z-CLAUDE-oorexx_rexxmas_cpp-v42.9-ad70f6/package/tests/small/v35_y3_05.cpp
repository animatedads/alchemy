 struct A{int n;};
int main(){ std::vector<A> a{A{3}}; std::optional<std::vector<A>> o=a; std::cout<<o->size()<<(*o)[0].n; o=std::vector<A>{A{1},A{2}}; std::cout<<o->size(); std::map<int,A> m{{1,A{4}}}; std::optional<std::map<int,A>> p; p=m; std::cout<<p->at(1).n; std::any x=a; std::cout<<std::any_cast<std::vector<A>>(x).size(); return 0; }

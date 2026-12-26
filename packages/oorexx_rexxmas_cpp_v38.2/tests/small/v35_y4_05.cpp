 struct S{std::set<int> s; std::unordered_map<int,std::string> u; std::function<int(int)> f;};
int main(){ S a; a.s={1,2}; a.u[3]="q"; a.f=[](int x){return x+1;}; S b=a; b.s.insert(9); b.u[3]+="r"; std::cout<<a.s.size()<<a.u[3]<<b.u[3]<<b.f(2); S c=std::move(a); std::cout<<a.s.size()<<c.s.size()<<a.u.empty(); std::vector<S> v{b,c}; v[0].s.clear(); std::cout<<b.s.size(); return 0; }

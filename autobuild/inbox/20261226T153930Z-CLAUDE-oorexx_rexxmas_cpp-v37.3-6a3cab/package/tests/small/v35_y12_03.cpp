 struct N{ int x; N(int v):x(v){} N(const N& o):x(o.x+1){ std::cout<<'c'; } ~N(){ std::cout<<'~'; } };
int main(){ std::vector<std::pair<int,N>> v; v.reserve(2); v.emplace_back(1,N(2)); std::cout<<'|'; auto c=v; std::cout<<c[0].second.x<<'|'; std::pair<int,N> p=v[0]; std::cout<<p.second.x<<'|'; return 0; }

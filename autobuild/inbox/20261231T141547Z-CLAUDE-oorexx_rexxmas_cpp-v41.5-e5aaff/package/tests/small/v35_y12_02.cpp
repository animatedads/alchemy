 struct N{ int x; N(int v):x(v){} N(const N& o):x(o.x+1){ std::cout<<'c'; } ~N(){ std::cout<<'~'; } };
int main(){ std::vector<std::vector<N>> m; m.reserve(3); { std::vector<N> t; t.reserve(2); t.emplace_back(1); m.push_back(t); } std::cout<<'|'; auto c=m; std::cout<<c[0][0].x<<'|'; return 0; }

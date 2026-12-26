 struct N{ int x; N(int v):x(v){} N(const N& o):x(o.x+1){ std::cout<<'c'; } ~N(){ std::cout<<'~'; } };
int main(){ std::map<int,N> m; m.emplace(1,N(2)); std::cout<<'|'; auto c=m; std::cout<<c.at(1).x<<'|'; std::map<int,N> d; d=c; std::cout<<'|'; return 0; }

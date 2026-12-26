 struct P{ int n; int m; };
int main(){ std::deque<P> d(2); std::cout<<d[1].n; std::list<P> l(1); std::cout<<l.front().n; std::vector<std::vector<P>> v(2,std::vector<P>(2)); std::cout<<v[1][1].m; std::unordered_map<std::string,P> u; std::cout<<u["a"].n; return 0; }

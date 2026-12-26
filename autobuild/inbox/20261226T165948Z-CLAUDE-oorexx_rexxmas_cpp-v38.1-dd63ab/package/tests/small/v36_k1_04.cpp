 struct P{ int n; int m; };
int main(){ std::vector<P> v; v.resize(2); std::cout<<v[1].m; v.emplace_back(); std::cout<<v[2].n; return 0; }

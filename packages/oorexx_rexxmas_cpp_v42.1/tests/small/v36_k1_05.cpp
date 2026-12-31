 struct P{ int n; int m; };
int main(){ std::map<int,P> m; std::cout<<m[1].m; m[2].n++; std::cout<<m[2].n; m.try_emplace(3); std::cout<<m[3].n; return 0; }

 struct P{ int x; explicit P(int v):x(v){} ~P(){x=0;} };
int main(){ std::unordered_map<int,std::vector<P>> u; { std::vector<P> t; t.push_back(P(3)); u.emplace(1,t); u[2]=t; u.insert({3,t}); } std::cout<<u[1][0].x<<u[2][0].x<<u[3][0].x; auto c=u; u.clear(); std::cout<<c[2][0].x; return 0; }

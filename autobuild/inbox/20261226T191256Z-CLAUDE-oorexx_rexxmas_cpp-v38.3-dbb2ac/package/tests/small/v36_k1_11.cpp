 struct P{ int n; int m; }; struct Q{ P p; std::vector<int> v; Q():p(){} };
int main(){ Q q; std::cout<<q.p.n<<q.v.size(); return 0; }

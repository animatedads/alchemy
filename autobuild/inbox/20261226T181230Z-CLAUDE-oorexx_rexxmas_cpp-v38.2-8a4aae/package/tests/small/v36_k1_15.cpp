 struct P{ int n; int m=4; }; struct Q{ P p; std::string s; }; 
int main(){ Q q; std::cout<<q.s.size()<<q.p.m; return 0; }

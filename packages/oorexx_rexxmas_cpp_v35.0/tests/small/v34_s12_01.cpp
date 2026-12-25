struct E2{ int a; int b=a+1; }; struct P{ int x=4; }; struct Q:P{ int y=3; };
int main(){ E2 f{7}; std::cout<<f.a<<f.b; Q q{{1},2}; std::cout<<q.x<<q.y; Q r{}; std::cout<<r.x<<r.y; Q s{{}, }; std::cout<<s.y; return 0; }

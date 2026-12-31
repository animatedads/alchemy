 struct P{ int x=7,y=0; }; void f(P p){ std::cout<<p.x<<p.y; } P g(){ return {.x=1,.y=6}; }
int main(){ f({.x=3}); P p{.y=2}; std::vector<P> v{{.x=1,.y=1},{.x=2}}; std::cout<<p.x<<p.y<<v[1].x; P q=g(); std::cout<<q.y; return 0; }

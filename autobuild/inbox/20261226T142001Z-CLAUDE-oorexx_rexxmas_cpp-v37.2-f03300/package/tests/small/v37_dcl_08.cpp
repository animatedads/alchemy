 struct P{ int x = 0; int y = 7; }; struct Q{ P p; int k; }; int f(P p){ return p.x + p.y; }
int main(){ P a{.x = 1, .y = 2}; P b{.y = 5}; P c{.x = 3}; Q q{.p = {.x = 1}, .k = 2}; Q r{.k = 9}; std::cout<<a.x<<a.y<<b.x<<b.y<<c.y<<q.p.y<<q.k<<r.p.y<<f({.x = 4, .y = 4}); return 0; }

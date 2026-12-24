struct Pair { int x; }; struct Pair f(struct Pair p) { p.x+=2; return p; } int main() { struct Pair p; p.x=3; struct Pair q=f(p); return p.x*10+q.x; }

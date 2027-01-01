 struct P { int x, y; }; struct S { union { P p; int n; } u; };
int main(){ S a{}; a.u.p = {3, 4}; S b = a; a.u.p.x = 9; std::cout << b.u.p.x << b.u.p.y << a.u.p.x; return 0; }

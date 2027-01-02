 struct P { int x, y; }; union U { P p; long l; };
int main(){ U u; u.p.x = 1; u.p.y = 2; std::cout << u.p.x + u.p.y << sizeof(U); u.l = 7; std::cout << u.l; U v = u; std::cout << v.l; v.p = P{3, 4}; U w; w = v; std::cout << w.p.y << '\n'; return 0; }

 union U { int i; char c[4]; }; struct B { unsigned x : 3; unsigned y : 5; };
int main(){ U u; u.i = 0x41424344; std::cout << u.c[0] << sizeof u << '\n'; B b{5, 3}; b.x += 4; std::cout << b.x << b.y << sizeof b << '\n'; return 0; }

 struct Shape { int kind; union { struct { int r; } circle; struct { int w, h; } rect; }; }; struct Bits { unsigned a : 3; unsigned b : 2; unsigned c : 1; };
int main(){ Shape s; s.kind = 1; s.circle.r = 2; Bits b{}; b.a = 5; b.b = 3; b.c = 1; b.a += 4; std::cout << s.circle.r << sizeof(Shape) << b.a << b.b << b.c << sizeof(Bits) << '\n'; return 0; }

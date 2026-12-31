 struct Bits { unsigned a : 3; unsigned b : 2; unsigned c : 1; };
int main(){ Bits b{}; b.a = 5; b.b = 3; b.c = 1; b.a += 4; std::cout << b.a << b.b << b.c << sizeof(Bits) << '\n'; return 0; }

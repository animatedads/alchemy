 enum A { a0, a1 = 2 }; enum B { b0 = -2, b1 = 1 }; enum class C { c0, c1 = 3 }; enum D : unsigned char { d0 }; struct S { A a : 2; D d : 8; C c : 3; B b : 2; int n : 3; };
int main(){ S s{}; s.a = a1; s.d = D(200); s.c = C::c1; s.b = b0; s.n = 5; std::cout << s.a << ' ' << int(s.d) << ' ' << int(s.c) << ' ' << s.b << ' ' << s.n; s.a = A(3); std::cout << s.a; return 0; }

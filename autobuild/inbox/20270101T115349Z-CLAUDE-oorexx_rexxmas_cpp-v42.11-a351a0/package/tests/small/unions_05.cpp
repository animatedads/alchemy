 struct A { int tag; int n; }; struct B { int tag; float f; }; union U { A a; B b; };
int main(){ U u; u.a.tag = 1; u.a.n = 9; std::cout << u.a.tag << u.a.n; u.b.tag = 2; u.b.f = 1.5f; std::cout << u.b.tag << u.b.f << '\n'; return 0; }

#include <iostream>
#include <string>
#include <vector>
struct A { int v; A() : v(1) { std::cout << "A()"; } A(int x, int y) : v(x + y) { std::cout << "A2"; } };
struct M { double d; M(double k) : d(k) { std::cout << "M" << d; } M() : M(2.5) { std::cout << "m"; } };
struct B : A { M m; std::vector<int> t; std::string s; B(int x) : A(x, 2), m(x), t(3, 7), s("hi") { std::cout << "B"; } B() : t{4, 5} { std::cout << "b"; } };
struct C : B { using B::B; };
int main() { B b(3); std::cout << b.v << b.m.d << b.t.size() << b.t[2] << b.s << "\n"; B c; std::cout << c.v << c.m.d << c.t[1] << "\n"; C d(9); std::cout << d.v << "\n"; C e; std::cout << e.v << "\n"; return 0; }

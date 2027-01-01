 struct S { int n = 0; S() { goto in; if (n) { in: n = 4; } } };
int main(){ S s; std::cout << s.n << '\n'; return 0; }

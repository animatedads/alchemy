 struct S { int v; int twice(int k) const { return 2 * v * k; } };
int main(){ int (S::*m)(int) const = &S::twice; S s{3}; S* sp = &s; int S::*f = &S::v; std::cout << (s.*m)(2) << (sp->*m)(1) << s.*f << sp->*f << '\n'; return 0; }

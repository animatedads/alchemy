 struct S{ int a, b; int add(int x) const { return a + b + x; } };
int main(){ S s{1, 2}; S* p = &s; int S::* m = &S::b; int (S::*f)(int) const = &S::add; std::cout<<s.*m<<p->*m<<(s.*f)(1)<<(p->*f)(2); m = &S::a; std::cout<<s.*m; auto g = &S::add; std::cout<<(s.*g)(3)<<std::invoke(g, s, 4)<<std::invoke(m, s)<<std::mem_fn(g)(s, 5); return 0; }

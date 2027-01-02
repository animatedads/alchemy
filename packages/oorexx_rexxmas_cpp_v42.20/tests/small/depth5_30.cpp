 struct A { virtual ~A() = default; }; struct B : A { int x; }; struct C {};
int main(){ std::cout << std::is_convertible_v<B*, A*> << std::is_convertible_v<A*, B*> << std::is_convertible_v<B*, void*> << std::is_convertible_v<C*, A*> << std::is_convertible_v<B*, B*> << std::is_convertible_v<int*, void*> << '\n'; return 0; }

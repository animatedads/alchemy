 struct B { int q = 2; }; struct S : B { int z = 3; }; int f(void* a) { return static_cast<S*>(a)->q + static_cast<S*>(a)->z; }
int main(){ S s; std::cout << f(&s); return 0; }

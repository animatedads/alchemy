 namespace ns { namespace inner { int f() { return 1; } } inline namespace v1 { int g() { return 2; } } } int h() { return 3; }
int main(){ std::cout << ns::inner::f() << ns::g() << ::h() << '\n'; using namespace ns; std::cout << g() << '\n'; return 0; }

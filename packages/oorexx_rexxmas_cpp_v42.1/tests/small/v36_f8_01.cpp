 struct S{ template<std::integral T> int f(T){return 1;} template<std::floating_point T> int f(T){return 2;} };
int main(){ S s; std::cout<<s.f(1)<<s.f(1.5); return 0; }

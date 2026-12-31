 struct S{ int k; template<std::integral T> S(T):k(1){} template<std::floating_point T> S(T):k(2){} };
int main(){ S a(1), b(1.5); std::cout<<a.k<<b.k; return 0; }

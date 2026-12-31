 struct S{ int k; template<class T> requires std::is_integral_v<T> S(T):k(1){} template<class T> S(T):k(2){} S(const char*):k(3){} };
int main(){ S a(1), b(1.5), c("x"); std::cout<<a.k<<b.k<<c.k; return 0; }

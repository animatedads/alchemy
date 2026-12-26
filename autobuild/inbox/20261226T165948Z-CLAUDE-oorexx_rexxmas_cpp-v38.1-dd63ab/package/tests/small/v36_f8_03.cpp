 struct S{ template<class T, std::enable_if_t<std::is_integral_v<T>,int> =0> int f(T){return 1;} template<class T, std::enable_if_t<!std::is_integral_v<T>,int> =0> int f(T){return 2;} };
int main(){ S s; std::cout<<s.f(1)<<s.f(2.5); return 0; }

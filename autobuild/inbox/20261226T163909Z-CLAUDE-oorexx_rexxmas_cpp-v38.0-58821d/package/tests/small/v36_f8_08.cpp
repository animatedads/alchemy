 struct S{ int t; template<class T> explicit S(T&& x) requires (!std::same_as<std::remove_cvref_t<T>,S>) :t(sizeof(T)){} };
int main(){ S a(5); S b(a); std::cout<<a.t<<b.t; int q=4; S c(q); std::cout<<c.t; return 0; }

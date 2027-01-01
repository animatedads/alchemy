 struct T{ static inline int n=0; int id; T():id(++n){ std::cout<<'+'<<id; } T(const T& o):id(++n){ std::cout<<'c'<<o.id<<id; } ~T(){ std::cout<<'-'<<id; } }; void f(T t){ std::cout<<'f'<<t.id; } T mk(){ T t; return t; }
int main(){ T a; T b(a); f(a); f(T()); T c=mk(); const T& r=mk(); std::cout<<'.'; return 0; }

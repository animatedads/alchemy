 template<class T> struct W{ T v; explicit W(T x):v(std::move(x)){} int k() const { if constexpr(std::is_arithmetic_v<T>) return 1+std::is_floating_point_v<T>; else return 0; } }; 
int main(){ W<int> a(1); W<std::string> b("q"); W c(2.5); std::cout<<a.k()<<b.k()<<c.k(); return 0; }

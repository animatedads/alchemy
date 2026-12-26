 template<class T> struct W{ T v; explicit W(T x):v(x){} int k() const { if constexpr(std::is_arithmetic_v<T>) return 1; else return 0; } int z() const { return sizeof(T); } }; 
int main(){ W c(2.5); std::cout<<c.k()<<c.z(); W<double> d(2.5); std::cout<<d.k()<<d.z(); return 0; }

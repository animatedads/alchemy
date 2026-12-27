template<class T> concept Num=std::is_arithmetic_v<T>; template<class T> requires Num<T> T sq(T x){ return x*x; } template<class T> T add(T a,T b){ return a+b; } template<Num T> int big(T){ return 1; } template<Num T> requires std::is_integral_v<T> int big(T){ return 2; }
int main(){ std::cout<<add(2,3)<<add(std::string("a"),std::string("b"))<<sq(4)<<big(3)<<big(3.5); return 0; }

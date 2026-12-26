 struct A{}; template<class T> concept Add=requires(T a,T b){ a+b; }; template<class T> int f(T){ if constexpr(Add<T>) return 1; else return 0; }
int main(){ std::cout<<f(3)<<f(std::string("x"))<<f(A{}); return 0; }

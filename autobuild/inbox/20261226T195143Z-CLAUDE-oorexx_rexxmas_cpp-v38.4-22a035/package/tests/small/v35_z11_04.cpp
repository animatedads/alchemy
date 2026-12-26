 template<class T> using If=std::enable_if_t<std::is_integral_v<T>,int>; template<class T> using Nif=std::enable_if_t<!std::is_integral_v<T>,int>; template<class T,If<T> =0> int g(T){ return 1; } template<class T,Nif<T> =0> int g(T){ return 2; }
int main(){ std::cout<<g(3)<<g(2.5); return 0; }

 template<typename T> std::string s(const T& x){ if constexpr(std::is_arithmetic_v<T>) return "n"; else if constexpr(std::is_convertible_v<T,std::string>) return '"'+std::string(x)+'"'; else return "?"; }
int main(){ std::cout<<s(1)<<s(std::string("ab"))<<s("cd"); return 0; }

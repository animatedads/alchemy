#include <iostream>
#include <type_traits>
#include <string>
#include <vector>
#include <sstream>
template<typename T,typename=void> struct has_size:std::false_type{}; template<typename T> struct has_size<T,std::void_t<decltype(std::declval<T>().size())>>:std::true_type{};
template<typename T> std::string show(const T& x){ if constexpr(std::is_same_v<T,bool>) return x?"yes":"no"; else if constexpr(std::is_arithmetic_v<T>){ std::ostringstream o; o<<x; return o.str(); } else if constexpr(std::is_convertible_v<T,std::string>) return '"'+std::string(x)+'"'; else if constexpr(has_size<T>::value){ std::string r="["; bool first=true; for(const auto& e:x){ if(!first) r+=", "; first=false; r+=show(e);} return r+"]"; } else return "?"; }
template<typename... A> std::string all(const A&... a){ std::string r; ((r+=show(a)+" "),...); return r; }
struct Odd{};
int main(){ std::cout<<all(1,2.5,true,std::string("x"),std::vector<int>{1,2},std::vector<std::vector<bool>>{{true},{}},Odd{})<<has_size<int>::value<<"\n"; }

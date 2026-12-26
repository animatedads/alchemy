 template<class T,class=void> struct S{ static std::string to(const T& t){ return "g"; } }; template<class T> struct S<std::optional<T>>{ static std::string to(const std::optional<T>& o){ return o?S<T>::to(*o):"nil"; } };
int main(){ std::cout<<S<std::optional<int>>::to(4); return 0; }

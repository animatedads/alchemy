 template<class T,class=void> struct S{ static std::string to(const T& t){ return "g"; } }; template<class T> std::string str(const T& t){ return S<T>::to(t); }
int main(){ std::cout<<str(42); return 0; }

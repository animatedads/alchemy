 template<typename T,typename U=void> struct H{static const int value=1;}; template<typename T> struct H<T,std::enable_if_t<std::is_integral<T>::value>>{static const int value=2;};
int main(){ std::cout<<H<int>::value<<H<double>::value; return 0; }

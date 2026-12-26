 template<class T> constexpr T pi=T(3.25); template<class T> inline constexpr bool big=sizeof(T)>4;
int main(){ std::cout<<pi<double><<pi<int><<big<char><<big<long>; return 0; }

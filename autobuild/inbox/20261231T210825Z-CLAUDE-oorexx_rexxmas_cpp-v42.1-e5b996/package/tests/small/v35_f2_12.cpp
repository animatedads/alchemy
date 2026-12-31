 template<class T,class U> struct Same{static constexpr bool value=false;}; template<class T> struct Same<T,T>{static constexpr bool value=true;}; template<class T> struct A{static const int n=0;}; template<class T,int N> struct A<T[N]>{static const int n=N;};
int main(){ std::cout<<Same<int,int>::value<<Same<int,char>::value<<A<int[3]>::n; return 0; }

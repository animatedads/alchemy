 template<class... T> struct L; template<> struct L<>{static constexpr int n=0;}; template<class H,class... T> struct L<H,T...>{static constexpr int n=1+L<T...>::n;};
int main(){ std::cout<<L<int,char,double>::n<<L<>::n; return 0; }

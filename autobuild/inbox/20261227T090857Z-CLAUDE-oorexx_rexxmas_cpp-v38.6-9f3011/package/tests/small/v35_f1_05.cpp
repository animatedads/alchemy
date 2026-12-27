 template<class T> struct P{using type=T;}; template<> struct P<int*>{using type=double;};
int main(){ P<int*>::type x=2.5; std::cout<<x; typename P<int>::type y=2.5; std::cout<<y; return 0; }

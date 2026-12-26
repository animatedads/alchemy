 template<class T> struct P{using type=T;}; 
int main(){ P<int>::type y=2.5; std::cout<<y; return 0; }

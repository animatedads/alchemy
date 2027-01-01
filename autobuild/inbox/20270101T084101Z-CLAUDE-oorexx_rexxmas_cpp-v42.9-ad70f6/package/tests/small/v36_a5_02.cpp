 template<class C> void f(){ C t{}; t+='a'; std::cout<<t; } template<class C> void g(C x){ C t{}; t+=x; std::cout<<t; C u=C(); u+=x; std::cout<<u; }
int main(){ f<std::string>(); f<char>(); g(std::string("x")); return 0; }

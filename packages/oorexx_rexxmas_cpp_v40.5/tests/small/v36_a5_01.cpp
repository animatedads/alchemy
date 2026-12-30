 template<class C> void f(){ typename C::value_type t{}; t+='a'; std::cout<<t; }
int main(){ f<std::vector<std::string>>(); f<std::vector<char>>(); return 0; }

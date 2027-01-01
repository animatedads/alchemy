 template<class C> typename C::value_type h(){ typename C::value_type t{}; t+='b'; return t; }
int main(){ std::cout<<h<std::vector<std::string>>().size()<<h<std::vector<char>>(); return 0; }

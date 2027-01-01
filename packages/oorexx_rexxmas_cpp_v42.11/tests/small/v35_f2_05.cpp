 struct A{int size(){return 1;}}; struct B{int f(){return 1;}}; template<typename T,typename=void> struct H:std::false_type{}; template<typename T> struct H<T,std::void_t<decltype(std::declval<T>().size())>>:std::true_type{};
int main(){ std::cout<<H<int>::value<<H<std::string>::value<<H<std::vector<int>>::value<<H<A>::value<<H<B>::value; return 0; }

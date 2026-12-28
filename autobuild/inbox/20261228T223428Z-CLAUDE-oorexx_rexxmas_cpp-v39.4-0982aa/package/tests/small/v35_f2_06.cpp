 struct A{using value_type=int;}; template<typename T,typename=void> struct H:std::false_type{}; template<typename T> struct H<T,std::void_t<typename T::value_type>>:std::true_type{};
int main(){ std::cout<<H<int>::value<<H<A>::value<<H<std::vector<int>>::value; return 0; }

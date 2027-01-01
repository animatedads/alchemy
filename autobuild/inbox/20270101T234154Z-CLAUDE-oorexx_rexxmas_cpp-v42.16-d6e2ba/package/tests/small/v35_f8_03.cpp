 void f(std::true_type){std::cout<<"T";} void f(std::false_type){std::cout<<"F";} template<class T> struct H:std::false_type{}; template<> struct H<int>:std::true_type{};
int main(){ f(H<int>{}); f(H<char>()); if(H<int>{}) std::cout<<"y"; if constexpr(H<int>::value) std::cout<<"z"; std::cout<<H<int>()<<!H<char>{}; return 0; }

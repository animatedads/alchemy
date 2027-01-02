 void f(std::true_type){std::cout<<"T";} void f(std::false_type){std::cout<<"F";} template<class T> void g(T t){ f(std::is_integral<T>{}); }
int main(){ f(std::is_integral<int>{}); f(std::is_integral<int>()); g(3); g(2.5); return 0; }

 struct S{ template<class T> int f(T){return 1;} int f(const std::string&){return 2;} };
int main(){ S s; std::cout<<s.f(1)<<s.f(std::string("a")); return 0; }

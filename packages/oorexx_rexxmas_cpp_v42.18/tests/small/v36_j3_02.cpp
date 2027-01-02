 template<class T> void f(T&){std::cout<<"L";} template<class T> void f(const T&){std::cout<<"C";} template<class T> void f(T&&){std::cout<<"R";}
int main(){ int x=1; const int c=2; f(x); f(c); f(3); f(std::move(x)); return 0; }

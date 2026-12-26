 template<class T> void f(T){std::cout<<"T";} template<class T> void f(std::vector<T>){std::cout<<"V";} template<class T> void f(T*){std::cout<<"P";} void f(std::string){std::cout<<"S";}
int main(){ f(std::vector<int>{1}); f(3); f(std::string("a")); int a[2]; f(a); int* p=a; f(p); return 0; }

 struct B{}; struct D:B{}; void f(const B&){std::cout<<"b";} void f(const D&){std::cout<<"d";} void g(B){std::cout<<"B";} template<class T> void g(const T&){std::cout<<"T";}
int main(){ f(D{}); f(B{}); D d; f(d); g(d); g(D{}); return 0; }

 struct X{}; struct Y{Y(){} Y(const X&){}}; void f(const X&){std::cout<<"x";} void f(const Y&){std::cout<<"y";} void f(int){std::cout<<"i";} struct B{}; struct D:B{}; void g(const X&){std::cout<<"x";} void g(const B&){std::cout<<"b";}
int main(){ f(X{}); f(Y{}); f(3); g(D{}); return 0; }

 struct B{int n=0; virtual ~B(){}}; struct D:B{}; void f(B& b){b.n++;} void h(const B& b){std::cout<<"c";} void f(const B& b){std::cout<<"k";}
int main(){ D d; f(d); h(d); std::cout<<d.n; return 0; }

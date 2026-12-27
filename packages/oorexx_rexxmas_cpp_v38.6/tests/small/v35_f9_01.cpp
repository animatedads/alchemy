 void f(int& x){x=1;} void g(double& x){x=2.5;} void h(int* p){p[1]=4;}
int main(){ int u; f(u); std::cout<<u; double d; g(d); std::cout<<d; std::string s; int a[3]; h(a); std::cout<<a[1]; return 0; }

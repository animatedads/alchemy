template<class T> void f(T x){ x[1]=8; } template<class T> void g(T& x){ std::cout<<sizeof(x)/sizeof(x[0]); }
int main(){ int a[3]={1,2,3}; auto p=a; ++p; std::cout<<*p<<*a<<*(a+2); auto& r=a; r[0]=7; std::cout<<a[0]<<sizeof(r)/sizeof(int); f(a); std::cout<<a[1]; g(a); return 0; }

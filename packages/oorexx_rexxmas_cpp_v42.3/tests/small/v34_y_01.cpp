struct V{ int d[2]={1,2}; int* begin(){ return d; } };
int main(){ V a; int* p=a.begin(); a.d[0]=7; std::cout<<*p<<(p==a.d)<<(a.d==p)<<(p==&a.d[0]); return 0; }

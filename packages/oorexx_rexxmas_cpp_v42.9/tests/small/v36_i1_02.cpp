 void f(int n,const char* const* a){ for(int i=0;i<n;++i) std::cout<<a[i]; }
int main(){ const char* v[]={"a","b"}; f(2,v); const char* const* p=v; std::cout<<p[1]; const int* const q=nullptr; std::cout<<(q==nullptr); return 0; }

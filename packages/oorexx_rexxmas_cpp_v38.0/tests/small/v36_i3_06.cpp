 const char* v[]={"a","b"}; void f(int n,const char* const* a){ for(int i=0;i<n;++i) std::cout<<a[i]; }
int main(){ f(2,v); return 0; }

 
int main(){ const char* const names[]={"a","b"}; for(const char* n:names) std::cout<<n; const char* const* p=names; std::cout<<*p<<p[1]; char const* q="z"; std::cout<<q; return 0; }

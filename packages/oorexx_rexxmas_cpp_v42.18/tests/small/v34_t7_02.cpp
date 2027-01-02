 struct S{char* p; size_t n; S(const char* s=""):p(new char[std::strlen(s)+1]),n(std::strlen(s)){std::memcpy(p,s,n+1);} ~S(){delete[] p;} friend void swap(S& a,S& b)noexcept{using std::swap; swap(a.p,b.p); swap(a.n,b.n);}};
int main(){ S a("x"),b; swap(a,b); std::cout<<b.p<<b.n; return 0; }

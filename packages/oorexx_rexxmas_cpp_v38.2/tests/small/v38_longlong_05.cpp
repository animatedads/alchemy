 template<class U> struct T { const char* n(){ return "other"; } }; template<> struct T<long long> { const char* n(){ return "LL"; } }; template<> struct T<long> { const char* n(){ return "L"; } };
int main(){ T<long long> x; T<long> y; T<unsigned long long> z; std::cout<<x.n()<<y.n()<<z.n(); return 0; }

 using V=std::variant<long,double>; template<class T> T g(const V& v,T f){ if(auto* p=std::get_if<T>(&v)) return *p; return f; }
int main(){ V a=1L,b=2.5; std::cout<<g(a,1L)<<g(b,1.0); return 0; }

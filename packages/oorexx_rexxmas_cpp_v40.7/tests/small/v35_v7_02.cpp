 using V=std::variant<long,double>; template<class T> void g(const V& v,T f){ if(auto* p=std::get_if<T>(&v)) std::cout<<*p; else std::cout<<'n'; }
int main(){ V a=1L,b=2.5; g(a,1L); g(b,1.0); return 0; }

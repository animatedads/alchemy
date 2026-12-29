 using V=std::variant<bool,long,double,std::string>; struct C{ template<class T> T get(const V& v,T f){ if(auto* p=std::get_if<T>(&v)) return *p; if constexpr(std::is_same_v<T,double>) if(auto* l=std::get_if<long>(&v)) return static_cast<double>(*l); return f; } };
int main(){ V a=2L; std::cout<<C{}.get(a,0.5); return 0; }

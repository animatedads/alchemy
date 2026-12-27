 using V=std::variant<long,double>; template<class T> void g(const V& v){ auto* p=std::get_if<T>(&v); std::cout<<(p!=nullptr)<<std::holds_alternative<T>(v); }
int main(){ V a=1L,b=2.5; g<long>(a); g<double>(b); g<double>(a); return 0; }

 struct C{ std::variant<long,double> v{7L}; template<class T> T get(T f) const { if(auto* p=std::get_if<T>(&v)) return *p; if constexpr(std::is_same_v<T,double>) { if(auto* l=std::get_if<long>(&v)) return static_cast<double>(*l); } throw 1; } };
int main(){ C c; std::cout<<c.get(1L); std::cout<<c.get(0.5); return 0; }

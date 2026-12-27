 struct C{ using V=std::variant<long,double>; std::map<std::string,V> v; template<class T> T get(const std::string& k,T f) const { const V& x=v.at(k); if(std::holds_alternative<T>(x)) return std::get<T>(x); throw 1; } };
int main(){ C a; a.v["r"]=2.5; a.v["p"]=8L; std::cout<<a.get("p",1L); std::cout<<a.get("r",0.5); return 0; }

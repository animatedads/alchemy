 struct C{ using V=std::variant<long,double>; std::map<std::string,V> v; template<class T> T get(const std::string& k,T f) const { if(auto it=v.find(k);it!=v.end()){ if(auto* p=std::get_if<T>(&it->second)) return *p; throw 1; } return f; } };
int main(){ C a; a.v["r"]=2.5; a.v["p"]=8L; std::cout<<a.get("p",1L); std::cout<<a.get("r",0.5); return 0; }

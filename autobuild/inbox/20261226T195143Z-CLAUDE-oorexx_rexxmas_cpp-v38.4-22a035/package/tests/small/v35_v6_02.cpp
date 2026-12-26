 using V=std::variant<bool,long,double,std::string>;
int main(){ V a=2L; const V& b=a; std::map<int,V> m{{1,a}}; auto it=m.find(1); if(auto* p=std::get_if<double>(&it->second)) std::cout<<'d'; else if(auto* l=std::get_if<long>(&it->second)) std::cout<<*l; return 0; }

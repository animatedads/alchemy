 struct Value; using Array=std::vector<Value>; using Object=std::map<std::string,Value>; struct Value{ std::variant<double,Array,Object> v; }; Value mk1(){ Array a; a.push_back({1.5}); return {a}; } Value mk2(){ Object o; o.emplace("k",mk1()); return {o}; }
int main(){ Value w=mk2(); auto& a=std::get<Array>(std::get<Object>(w.v).at("k").v); std::cout<<a.size()<<a[0].v.index(); return 0; }

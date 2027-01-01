 struct Value; using Array=std::vector<Value>; using Object=std::map<std::string,Value>; struct Value{ std::variant<double,Array,Object> v; }; Value mk1(){ Array a; a.push_back({1.5}); return {a}; }
int main(){ std::variant<double,Array,Object> w; { Object o; o.emplace("k",mk1()); w=o; } auto& a=std::get<Array>(std::get<Object>(w).at("k").v); std::cout<<a.size()<<a[0].v.index(); return 0; }

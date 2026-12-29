 struct Value; using Array=std::vector<Value>; struct Value{ std::variant<double,Array> v; };
int main(){ Array a; a.push_back(Value{2.5}); std::cout<<a[0].v.index(); Value v{a}; std::cout<<v.v.index(); return 0; }

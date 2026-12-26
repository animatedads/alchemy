 struct Value; using Array=std::vector<Value>; struct Value{ std::variant<double,Array> v; };
int main(){ Array a; a.push_back(Value{2.5}); Value w; w.v=a; std::cout<<w.v.index(); return 0; }

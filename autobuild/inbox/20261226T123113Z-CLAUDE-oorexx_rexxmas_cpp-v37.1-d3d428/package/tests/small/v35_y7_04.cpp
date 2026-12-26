 struct Value; using Array=std::vector<Value>; struct Value{ std::variant<double,Array> v; }; Value mk1(){ Array a; a.push_back({1.5}); return {a}; }
int main(){ Array o; { Value t=mk1(); o.push_back(std::move(t)); } std::cout<<3; std::cout<<std::get<Array>(o[0].v)[0].v.index(); Value z=o[0]; std::cout<<4; return 0; }

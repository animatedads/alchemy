 struct Value; using Array=std::vector<Value>; struct Value{ std::variant<double,Array> v; }; Value mk(){ Array o; o.push_back(Value{1.5}); Value r; r.v=o; return r; }
int main(){ Value a=mk(); Value b=a; std::cout<<std::get<Array>(b.v)[0].v.index(); Value c=std::move(a); std::cout<<std::get<Array>(c.v)[0].v.index(); std::cout<<std::get<Array>(a.v).size(); return 0; }

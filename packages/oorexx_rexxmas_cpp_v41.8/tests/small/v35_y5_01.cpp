 struct Value; using Array=std::vector<Value>; struct Value{ std::variant<double,Array> v; }; Value mk(){ Array o; o.push_back(Value{1.5}); Value r; r.v=o; return r; }
int main(){ Array o; o.push_back(mk()); std::cout<<o[0].v.index()<<std::get<Array>(o[0].v)[0].v.index(); return 0; }

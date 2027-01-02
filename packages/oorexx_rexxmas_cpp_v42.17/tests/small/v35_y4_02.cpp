 struct Value; using Array=std::vector<Value>; struct Value{ std::variant<double,Array> v; }; Value one(){return {2.5};} Value mk(){ Array o; o.push_back(one()); o.push_back(Value{1.0}); return {o}; }
int main(){ Value v=mk(); std::cout<<v.v.index()<<std::get<Array>(v.v)[0].v.index(); return 0; }

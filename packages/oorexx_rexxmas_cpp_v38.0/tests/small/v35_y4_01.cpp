 struct Value; using Object=std::map<std::string,Value>; struct Value{ std::variant<double,Object> v; }; Value one(){return {2.5};} Value mk(){ Object o; o.emplace("a",one()); o.emplace("b",Value{1.0}); return {o}; }
int main(){ Value v=mk(); std::cout<<v.v.index()<<std::get<Object>(v.v).at("a").v.index(); return 0; }

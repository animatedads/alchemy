 struct Value; using Array=std::vector<Value>; struct Value{ std::variant<double,Array> v; };
int main(){ Array a; a.push_back(Value{2.5}); std::variant<int,Array> q=a; std::cout<<q.index(); return 0; }

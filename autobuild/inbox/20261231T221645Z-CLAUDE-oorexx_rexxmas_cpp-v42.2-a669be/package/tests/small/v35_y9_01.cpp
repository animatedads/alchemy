 struct Value; using Array=std::vector<Value>; struct Value{ std::variant<double,Array> v; }; Value mk1(){ Array a; a.push_back({1.5}); return {a}; }
int main(){ Array a; a.push_back(mk1()); Array p=a; std::cout<<4; return 0; }

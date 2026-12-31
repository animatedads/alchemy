 struct Value; using Array=std::vector<Value>; struct Value{ std::variant<double,Array> v; }; Value mk1(){ Array a; a.push_back({1.5}); return {a}; } Value f(){ Array o; o.push_back(mk1()); Value p{o}; return {o}; }
int main(){ f(); std::cout<<4; return 0; }

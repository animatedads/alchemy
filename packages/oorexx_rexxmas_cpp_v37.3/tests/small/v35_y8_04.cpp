 struct Value; using Array=std::vector<Value>; struct Value{ std::variant<double,Array> v; }; Value mk1(){ Array a; Value k{1.5}; a.push_back(k); Value r{a}; return r; } 
int main(){ Value q=mk1(); Array a; a.push_back(q); Value r{a}; std::cout<<1; Value s{a}; return 0; }

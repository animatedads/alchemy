 struct Value; using Array=std::vector<Value>; struct Value{ std::variant<double,Array> v; }; Value mk1(){ Array a; a.push_back({1.5}); return {a}; } Value mk2(){ Array a; a.push_back(mk1()); return {a}; }
int main(){ Value q=mk2(); std::cout<<1; return 0; }

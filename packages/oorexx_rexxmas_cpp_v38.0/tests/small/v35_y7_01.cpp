 struct Value; using Array=std::vector<Value>; struct Value{ std::variant<double,Array> v; }; Value mk1(){ Array a; a.push_back({1.5}); return {a}; }
int main(){ Value q=mk1(); std::cout<<1; Value r=q; std::cout<<2; Array o; o.push_back(q); std::cout<<3; Array p=o; std::cout<<4; return 0; }

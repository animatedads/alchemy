 struct Value; using Array=std::vector<Value>; struct Value{ std::variant<double,Array> v; }; Value mk1(){ Array a; Value k{1.5}; a.push_back(k); Value r{a}; return r; } Value mk2(){ Array a; Value u=mk1(); a.push_back(u); Value r{a}; return r; }
int main(){ Value q=mk2(); std::cout<<1; return 0; }

 struct Value{ double d=0; std::vector<Value> a; std::map<std::string,Value> m; }; Value mk1(){ Value v; v.a.push_back(Value{2.5}); return v; } Value mk2(){ Value v; v.m.emplace("k",mk1()); Value c=v; return c; }
int main(){ Value w=mk2(); std::cout<<w.m.at("k").a.size()<<w.m.at("k").a[0].d; return 0; }

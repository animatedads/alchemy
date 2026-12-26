 struct Value{ double d=0; std::vector<Value> a; std::map<std::string,Value> m; }; Value mk1(){ Value v; v.a.push_back(Value{2.5}); return v; }
int main(){ Value w; { Value v; v.m["q"]=mk1(); w=v; } std::cout<<w.m.at("q").a.size()<<w.m.at("q").a[0].d; return 0; }

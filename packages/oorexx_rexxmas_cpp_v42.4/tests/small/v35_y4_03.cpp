 struct Value; using Array=std::vector<Value>; struct Value{ std::variant<double,Array> v; }; Value mk(int n){ if(!n) return {1.5}; Array o; o.push_back(mk(n-1)); return {o}; }
int main(){ Value v=mk(2); std::cout<<v.v.index()<<std::get<Array>(v.v)[0].v.index()<<std::get<Array>(std::get<Array>(v.v)[0].v)[0].v.index(); return 0; }

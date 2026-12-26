 struct P{int a,b; bool operator==(const P&)const=default;}; namespace std{ template<> struct hash<P>{size_t operator()(const P& p)const{return p.a;}}; }
int main(){ std::unordered_set<P> s; s.insert({1,2}); s.insert({1,2}); std::cout<<s.size(); return 0; }

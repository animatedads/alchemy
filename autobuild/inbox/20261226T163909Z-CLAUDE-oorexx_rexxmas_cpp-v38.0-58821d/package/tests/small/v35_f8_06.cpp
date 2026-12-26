 struct P{int a,b; bool operator==(const P&)const=default;}; template<> struct std::hash<P>{size_t operator()(const P& p)const noexcept{return std::hash<int>{}(p.a)^(std::hash<int>{}(p.b)<<1);}};
int main(){ std::unordered_set<P> s; s.insert({1,2}); s.insert({1,2}); s.insert({3,2}); std::cout<<s.size()<<s.contains({3,2}); return 0; }

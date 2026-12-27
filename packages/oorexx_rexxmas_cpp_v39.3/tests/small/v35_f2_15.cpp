 struct P{int a,b;}; template<class T> struct Hash; template<> struct Hash<P>{size_t operator()(const P& p)const{return p.a*31+p.b;}};
int main(){ std::cout<<Hash<P>{}(P{1,2})<<std::hash<int>{}(3); std::unordered_map<P,int,Hash<P>> m; return 0; }

 struct P{int a,b; bool operator<(const P& o)const{return a<o.a;}};
int main(){ std::multiset<P> s; s.insert({2,1}); s.insert({1,2}); s.insert({2,3}); for(auto& p:s) std::cout<<p.a<<p.b<<" "; std::vector<int> v{2,1,2}; std::multiset<int> q(v.begin(),v.end()); std::cout<<q.size()<<std::accumulate(q.begin(),q.end(),0); q.clear(); std::cout<<q.empty(); return 0; }

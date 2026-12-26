 struct S{ mutable std::map<int,int> m; mutable int n=0; mutable std::vector<int> v; int f(int k) const { ++n; n+=1; v.push_back(k); v[0]=3; if(auto i=m.find(k); i!=m.end()) return i->second+10; return m[k]=k*2; } };
int main(){ const S s; std::cout<<s.f(1)<<s.f(1)<<s.n; return 0; }

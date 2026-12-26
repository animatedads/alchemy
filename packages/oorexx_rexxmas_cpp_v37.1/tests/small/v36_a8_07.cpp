 struct V{ std::vector<int> d; }; V& operator<<(V& v,int x){ v.d.push_back(x); return v; } V operator+(int x,V v){ v.d.push_back(x); return v; }
int main(){ V v; v<<1<<2; std::cout<<v.d.size(); v=3+v; std::cout<<v.d.size(); return 0; }

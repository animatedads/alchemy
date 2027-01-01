 struct N{ std::vector<int> v; }; int f(std::string_view p){ int k=0; for(char c:p) k+=c; return k; }
int main(){ N r; r.v.push_back(3); const N* n=&r; std::cout<<n->v[0]<<f("te"); return 0; }

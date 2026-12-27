 std::set<int> stp(const std::set<int>& w){ std::set<int> out=w; out.insert(9); return out; }
int main(){ std::set<int> g{1,2}; g=stp(g); std::cout<<g.size(); return 0; }

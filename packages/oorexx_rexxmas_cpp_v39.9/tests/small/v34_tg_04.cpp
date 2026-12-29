 std::map<int,int> stp(const std::map<int,int>& w){ auto out=w; out[9]=3; return out; }
int main(){ std::map<int,int> g{{1,2}}; g=stp(g); std::cout<<g.size()<<g[9]; return 0; }

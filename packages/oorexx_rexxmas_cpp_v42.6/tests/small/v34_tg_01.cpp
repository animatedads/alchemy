 using W=std::set<std::pair<int,int>>; W stp(const W& w){ W out=w; return out; }
int main(){ W g{{0,1},{1,2}}; g=stp(g); std::cout<<g.size(); return 0; }

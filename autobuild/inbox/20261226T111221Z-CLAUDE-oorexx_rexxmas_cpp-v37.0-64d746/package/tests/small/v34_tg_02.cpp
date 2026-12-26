 using W=std::set<std::pair<int,int>>;
int main(){ W g{{0,1},{1,2}}; g=W{{3,4},{5,6}}; std::cout<<g.size(); return 0; }

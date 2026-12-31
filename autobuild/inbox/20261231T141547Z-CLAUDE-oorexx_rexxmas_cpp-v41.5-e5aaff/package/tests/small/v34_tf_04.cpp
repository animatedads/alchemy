 using Cell=std::pair<int,int>; using W=std::set<Cell>;
int main(){ W a{{0,1},{1,2},{2,0}}; std::cout<<a.size(); W b{{1,2},{2,3},{3,1},{3,2},{3,3}}; std::cout<<b.size(); return 0; }

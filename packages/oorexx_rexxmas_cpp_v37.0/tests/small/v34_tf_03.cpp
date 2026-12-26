 using Cell=std::pair<int,int>; using W=std::set<Cell>;
int main(){ W g{{0,1},{1,2},{2,0},{2,1},{2,2}}; std::cout<<(g==W{{1,2},{2,3},{3,1},{3,2},{3,3}}); for(int i=0;i<2;i++) std::cout<<(g.contains({i,1})?'#':'.'); return 0; }

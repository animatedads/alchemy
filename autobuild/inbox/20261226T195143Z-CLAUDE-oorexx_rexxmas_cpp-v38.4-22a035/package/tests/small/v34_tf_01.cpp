 using Cell=std::pair<int,int>; using W=std::set<Cell>;
int main(){ W w{{1,2}}; Cell c{1,2}; int k=2; if(k==3||(k==2&&w.count(c))) std::cout<<"y"; std::cout<<w.count(c)<<w.count({1,3}); return 0; }

 using W=std::set<std::pair<int,int>>;
int main(){ std::set<std::pair<int,int>> a{{1,2},{2,3}}; std::cout<<(a==std::set<std::pair<int,int>>{{1,2},{2,3}}); std::cout<<(a==W{{1,2}}); return 0; }

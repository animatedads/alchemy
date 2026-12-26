 
int main(){ std::vector<std::vector<int>> g(3,std::vector<int>(2,1)); g[1][1]=5; auto h=g; h[0][0]=9; int s=0; for(auto& r:g) for(int x:r) s+=x; std::cout<<s<<h[0][0]<<g[0][0]; g.resize(1); g.shrink_to_fit(); std::cout<<g.size()<<g.at(0).size(); return 0; }

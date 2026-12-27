 using Cell=std::pair<int,int>; using W=std::set<Cell>;
int main(){ const W w{{0,1},{1,2}}; std::map<Cell,int> n; for(const auto& [r,c]:w) for(int dr=-1;dr<=1;++dr) for(int dc=-1;dc<=1;++dc) if(dr||dc) ++n[{r+dr,c+dc}]; std::cout<<n.size(); return 0; }

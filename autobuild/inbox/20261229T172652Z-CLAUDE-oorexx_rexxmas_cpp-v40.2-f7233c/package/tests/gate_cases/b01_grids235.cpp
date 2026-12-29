int main(){
 std::vector<std::vector<int>> g(2,std::vector<int>(2,6));
 g.push_back({2,4});
 int s=0; for(const auto& r:g) for(int x:r) s+=x;
 std::cout<<g.size()<<g[0].size()<<" "<<s;
 return 0;
}

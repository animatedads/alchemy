 using P=std::pair<int,int>;
int main(){ std::map<P,int> n; P c{1,1}; ++n[{c.first+1,c.second}]; for(const auto& [cell,k]:n) std::cout<<cell.first<<k; std::set<P> s; s.insert({3,4}); for(auto& [r,q]:s) std::cout<<r<<q; std::cout<<s.contains({3,4}); return 0; }

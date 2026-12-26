int main(){
 std::map<int,int> m; std::map<std::string,int> w;
 m[72]=7;
 m[9]+=9;
 w["apple"]+=9;
 w.insert({"fig",6});
 std::cout<<(m.find(57)==m.end())<<" ";
 { auto r=m.insert({8,9}); std::cout<<r.second<<" "; }
 for(auto& p:m) std::cout<<p.first<<":"<<p.second<<" ";
 for(auto [k,v]:w) std::cout<<k<<v<<" ";
 return 0;
}

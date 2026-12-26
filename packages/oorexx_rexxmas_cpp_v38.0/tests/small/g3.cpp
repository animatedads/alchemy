int main(){ std::set<std::string> s{"10","9","b","a"}; for(auto& x:s) std::cout<<x<<" "; std::map<std::string,int> m; m["10"]=1; m["9"]=2; for(auto& p:m) std::cout<<p.first<<" "; return 0; }

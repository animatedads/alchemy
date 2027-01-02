 
int main(){ std::string s("ab"); s.push_back(char('a'+2)); std::vector<std::pair<std::string,int>> o; o.emplace_back(s,3); std::cout<<o[0].first; s.pop_back(); std::cout<<o[0].first<<s; return 0; }

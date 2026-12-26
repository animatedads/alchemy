 struct T{ void f(std::string& p, std::vector<std::pair<std::string,int>>& o) const { o.emplace_back(p,3); p.push_back(char('a'+1)); if(o.size()<3) f(p,o); p.pop_back(); } };
int main(){ T t; std::string p("a"); std::vector<std::pair<std::string,int>> o; t.f(p,o); std::cout<<o.size(); return 0; }

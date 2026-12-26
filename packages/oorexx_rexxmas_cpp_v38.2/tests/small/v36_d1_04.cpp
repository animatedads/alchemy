int main(){ char b[8]="ab"; std::string_view w=b; std::cout<<w.size(); std::vector<std::string> v; v.push_back(b); v.emplace_back(b); std::cout<<v[1]<<v[0].size(); return 0; }

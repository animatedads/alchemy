 #include <vector>
int main(){ std::vector<std::pair<std::string,int>> v{{"x",1},{"y",2}}; for (auto it = v.begin(); it != v.end(); ++it) { it->second *= 2; std::cout << it->first << it->second << it->first.size(); } auto it = std::find_if(v.begin(), v.end(), [](const auto& p){ return p.second == 4; }); std::cout << it->first << '\n'; return 0; }

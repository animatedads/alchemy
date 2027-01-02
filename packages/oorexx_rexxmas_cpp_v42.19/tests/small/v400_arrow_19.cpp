 #include <map>
int main(){ std::map<std::string, std::vector<int>> m; m["a"].push_back(1); m["a"].push_back(2); m["b"]; for (auto it = m.begin(); it != m.end(); ++it) std::cout << it->first << it->second.size(); auto f = m.find("a"); f->second.clear(); std::cout << m["a"].size() << m.count("z") << '\n'; return 0; }

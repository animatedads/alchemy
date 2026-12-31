 #include <map>
int main(){ std::map<std::string, int> m{{"b", 2}, {"a", 1}}; for (const auto& [k, v] : m) std::cout << k << v; auto [it, ok] = m.insert({"c", 3}); std::cout << ok << it->first; if (auto f = m.find("a"); f != m.end()) std::cout << f->second; std::cout << '\n'; return 0; }

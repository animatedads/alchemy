 #include <map>
int main(){ std::map<std::string, int> a{{"a", 1}, {"b", 2}}, b{{"b", 20}, {"c", 3}, {"d", 4}}; a.merge(b); for (auto& [k, v] : a) std::cout << k << v; std::cout << '|'; for (auto& [k, v] : b) std::cout << k << v; std::cout << a.size() << b.size() << '\n'; return 0; }

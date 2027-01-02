 #include <map>
int main(){ std::vector<int, std::allocator<int>> v{1, 2}; std::set<int, std::less<int>> s{2, 1}; std::map<int, int, std::greater<int>> m{{1, 2}, {3, 4}}; std::cout << v.size() << *s.begin() << m.begin()->first << '\n'; return 0; }

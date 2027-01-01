 #include <vector>
int main(){ std::list<std::pair<int,int>> l{{1,2}}; std::cout << l.rbegin()->second << l.begin()->first << '\n'; std::vector<std::vector<int>> g{{1,2},{3}}; auto it = g.begin(); it->push_back(9); std::cout << it->size() << g[0].back() << (g.end() - 1)->front() << '\n'; return 0; }

 #include <map>
int main(){ std::map<int,int> m{{1,2},{3,4}}; for (std::map<int,int>::reverse_iterator it = m.rbegin(); it != m.rend(); ++it) std::cout << it->first << it->second; std::cout << '\n'; return 0; }

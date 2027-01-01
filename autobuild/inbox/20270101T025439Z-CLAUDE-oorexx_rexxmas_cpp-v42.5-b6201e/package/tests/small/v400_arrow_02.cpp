 #include <set>
int main(){ std::set<std::string> s{"b","aa"}; auto it = s.rbegin(); std::cout << it->size() << (*it).size() << s.begin()->size() << '\n'; std::map<std::string,int> m{{"k",1}}; auto mi = m.rbegin(); std::cout << mi->first << mi->second << mi->first.size() << '\n'; return 0; }

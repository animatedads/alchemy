 #include <map>
int main(){ std::map<int, std::string> m{{1,"one"}}; std::cout << m.begin()->second.size() << m.find(1)->second << '\n'; return 0; }

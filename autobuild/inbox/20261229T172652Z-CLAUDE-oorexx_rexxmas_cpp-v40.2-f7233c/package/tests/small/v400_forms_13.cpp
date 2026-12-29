 #include <set>
int main(){ std::set<std::string> s{"b","a"}; std::set<std::string>::const_reverse_iterator it = s.rbegin(); std::cout << *it << '\n'; return 0; }

 #include <string>
int main(){ std::string s = "abc"; for (std::string::reverse_iterator it = s.rbegin(); it != s.rend(); ++it) std::cout << *it; std::string::const_reverse_iterator c = s.crbegin(); std::cout << *c << '\n'; return 0; }

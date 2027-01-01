 #include <algorithm>
int main(){ std::string s = "Hello, World"; std::string up; for (char c : s) up += std::toupper(static_cast<unsigned char>(c)); std::reverse(s.begin(), s.end()); auto pos = up.find("WORLD"); std::cout << up << ' ' << s << ' ' << pos << ' ' << up.substr(pos, 3) << ' ' << std::count(up.begin(), up.end(), 'L') << '\n'; return 0; }

 #include <regex>
int main(){ std::string s = "a,b;c"; std::regex re("[,;]"); std::sregex_token_iterator it(s.begin(), s.end(), re, -1), end; for (; it != end; ++it) std::cout << *it << '|'; std::cout << std::regex_replace(s, re, "-") << std::regex_match("ab12", std::regex("[a-z]+\\d+")) << '\n'; return 0; }

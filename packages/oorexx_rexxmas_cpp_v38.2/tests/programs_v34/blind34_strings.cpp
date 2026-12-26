#include <iostream>
#include <string>
#include <vector>
#include <sstream>
#include <algorithm>
#include <string_view>
std::vector<std::string> split(const std::string& s, char d) { std::vector<std::string> out; std::stringstream ss(s); std::string t; while (std::getline(ss, t, d)) out.push_back(t); return out; }
std::string join(const std::vector<std::string>& v, std::string_view sep) { std::string r; for (size_t i = 0; i < v.size(); ++i) { if (i) r += sep; r += v[i]; } return r; }
std::string trim(std::string s) { auto b = s.find_first_not_of(" \t"); if (b == std::string::npos) return ""; auto e = s.find_last_not_of(" \t"); return s.substr(b, e - b + 1); }
bool palindrome(std::string_view s) { return std::equal(s.begin(), s.begin() + s.size() / 2, s.rbegin()); }
std::string caesar(std::string s, int k) { for (char& c : s) { if (c >= 'a' && c <= 'z') c = static_cast<char>('a' + (c - 'a' + k + 26) % 26); } return s; }
int main() {
  auto p = split("a,b,,c d", ','); std::cout << p.size() << ' ' << join(p, "-") << '\n';
  std::cout << '[' << trim("  \tpad me ") << "][" << trim("   ") << "]\n";
  std::cout << palindrome("level") << palindrome("levels") << ' ' << caesar("xyz abc", 3) << ' ' << caesar(caesar("hello", 5), -5) << '\n';
  std::string s = "one two two three two"; size_t pos = 0; int n = 0; while ((pos = s.find("two", pos)) != std::string::npos) { s.replace(pos, 3, "2"); ++n; pos += 1; }
  std::cout << s << ' ' << n << '\n'; std::reverse(s.begin(), s.end()); std::cout << s << ' ' << std::count(s.begin(), s.end(), 'e') << '\n';
  std::string num = std::to_string(1234567); for (int i = static_cast<int>(num.size()) - 3; i > 0; i -= 3) num.insert(i, ","); std::cout << num << '\n';
}

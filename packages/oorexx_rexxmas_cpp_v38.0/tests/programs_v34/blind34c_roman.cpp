#include <iostream>
#include <string>
#include <utility>
#include <array>
#include <unordered_map>
#include <cctype>
std::string roman(int n) { static const std::array<std::pair<int, const char*>, 13> t{{{1000, "M"}, {900, "CM"}, {500, "D"}, {400, "CD"}, {100, "C"}, {90, "XC"}, {50, "L"}, {40, "XL"}, {10, "X"}, {9, "IX"}, {5, "V"}, {4, "IV"}, {1, "I"}}}; std::string s; for (const auto& [v, r] : t) while (n >= v) { s += r; n -= v; } return s; }
int value(const std::string& s) { static const std::unordered_map<char, int> m{{'I', 1}, {'V', 5}, {'X', 10}, {'L', 50}, {'C', 100}, {'D', 500}, {'M', 1000}}; int t = 0; for (std::size_t i = 0; i < s.size(); ++i) { int v = m.at(s[i]); if (i + 1 < s.size() && v < m.at(s[i + 1])) t -= v; else t += v; } return t; }
std::string rle(const std::string& s) { std::string o; for (std::size_t i = 0; i < s.size();) { std::size_t j = i; while (j < s.size() && s[j] == s[i]) ++j; o += std::to_string(j - i) + s[i]; i = j; } return o; } std::string unrle(const std::string& s) { std::string o; int n = 0; for (char c : s) if (std::isdigit(static_cast<unsigned char>(c))) n = n * 10 + (c - '0'); else { o.append(n, c); n = 0; } return o; }
std::string base(unsigned long n, int b) { const char* d = "0123456789abcdef"; std::string s; do s.insert(s.begin(), d[n % b]); while (n /= b); return s; }
int main() { for (int n : {1994, 2024, 49}) std::cout << roman(n) << '=' << value(roman(n)) << ' '; std::cout << rle("aaabccdddd") << ' ' << unrle(rle("wwwwwwwwwwwwxyz")) << ' ' << base(255, 2) << ' ' << base(48879, 16) << ' ' << base(0, 8) << '\n'; }

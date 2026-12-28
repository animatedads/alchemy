#include <iostream>
#include <string>
#include <vector>
#include <sstream>
#include <algorithm>
#include <iomanip>
std::vector<std::string> wrap(const std::string& text, std::size_t width) { std::istringstream in(text); std::vector<std::string> lines; std::string word, line; while (in >> word) { if (!line.empty() && line.size() + 1 + word.size() > width) { lines.push_back(line); line.clear(); } if (!line.empty()) line += ' '; line += word; } if (!line.empty()) lines.push_back(line); return lines; }
std::string center(const std::string& s, std::size_t w, char f = ' ') { if (s.size() >= w) return s; std::size_t l = (w - s.size()) / 2; return std::string(l, f) + s + std::string(w - s.size() - l, f); }
std::string justify(const std::string& l, std::size_t w) { auto n = std::count(l.begin(), l.end(), ' '); if (n == 0) return l; std::size_t extra = w - l.size(); std::string o; int i = 0; for (char c : l) { o += c; if (c == ' ') { std::size_t add = extra / n + (i < static_cast<int>(extra % n) ? 1 : 0); o.append(add, ' '); ++i; } } return o; }
std::string title(std::string s) { bool up = true; for (auto& c : s) { if (up && std::islower(static_cast<unsigned char>(c))) c = static_cast<char>(std::toupper(static_cast<unsigned char>(c))); up = c == ' '; } return s; }
int main() { auto l = wrap("the quick brown fox jumps over the lazy dog and runs away", 16); for (std::size_t i = 0; i < l.size(); ++i) std::cout << std::setw(2) << i + 1 << " |" << (i + 1 < l.size() ? justify(l[i], 16) : l[i]) << "|\n"; std::cout << center("hi", 7, '*') << center("long text", 4) << ' ' << title("hello big world") << '\n'; std::string s = "a-b_c"; std::replace_if(s.begin(), s.end(), [](char c) { return !std::isalnum(static_cast<unsigned char>(c)); }, '.'); std::cout << s << ' ' << (s < "a.c") << s.find_last_of('.') << s.rfind("b") << '\n'; }

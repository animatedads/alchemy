// text processing: word wrap, tokenizer with regex, caesar, roman, diff, csv, stable grouping
#include <algorithm>
#include <cctype>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <iterator>
#include <map>
#include <numeric>
#include <regex>
#include <sstream>
#include <string>
#include <string_view>
#include <vector>
using namespace std::string_literals; using namespace std::string_view_literals;
std::vector<std::string> wrap(std::string_view t, std::size_t w) { std::vector<std::string> out(1); std::istringstream in{std::string(t)}; for (std::string x; in >> x;) { auto& l = out.back(); if (!l.empty() && l.size() + 1 + x.size() > w) out.push_back(x); else (l += l.empty() ? "" : " ") += x; } return out; }
std::string justify(const std::string& l, std::size_t w) { auto n = std::count(l.begin(), l.end(), ' '); if (!n) return l; std::string o; auto extra = w - l.size(); for (char c : l) { o += c; if (c == ' ') { auto k = extra / n + (extra % n != 0); o.append(k, ' '); extra -= k; --n; } } return o; }
std::string roman(int n) { static const std::pair<int, const char*> t[] = {{1000, "M"}, {900, "CM"}, {500, "D"}, {400, "CD"}, {100, "C"}, {90, "XC"}, {50, "L"}, {40, "XL"}, {10, "X"}, {9, "IX"}, {5, "V"}, {4, "IV"}, {1, "I"}}; std::string r; for (auto& [v, s] : t) for (; n >= v; n -= v) r += s; return r; }
std::vector<std::vector<std::string>> csv(std::istream& in) { std::vector<std::vector<std::string>> rows; std::string line; while (std::getline(in, line)) { auto& r = rows.emplace_back(1); bool q = false; for (std::size_t i = 0; i < line.size(); ++i) { char c = line[i]; if (q) { if (c != '"') r.back() += c; else if (i + 1 < line.size() && line[i + 1] == '"') r.back() += '"', ++i; else q = false; } else if (c == '"') q = true; else if (c == ',') r.emplace_back(); else r.back() += c; } } return rows; }
std::string diff(const std::vector<std::string>& a, const std::vector<std::string>& b) { std::vector<std::vector<int>> l(a.size() + 1, std::vector<int>(b.size() + 1)); for (int i = a.size(); i-- > 0;) for (int j = b.size(); j-- > 0;) l[i][j] = a[i] == b[j] ? 1 + l[i + 1][j + 1] : std::max(l[i + 1][j], l[i][j + 1]); std::string o; std::size_t i = 0, j = 0; while (i < a.size() || j < b.size()) if (i < a.size() && j < b.size() && a[i] == b[j]) o += " " + a[i++], ++j; else if (j == b.size() || (i < a.size() && l[i + 1][j] >= l[i][j + 1])) o += " -" + a[i++]; else o += " +" + b[j++]; return o; }
int main() {
  const auto text = "The quick brown fox jumps over the lazy dog while nobody is really looking at all"sv; for (auto& l : wrap(text, 24)) std::cout << '|' << justify(l, 24) << "|\n"; for (int n : {1994, 2027, 49}) std::cout << roman(n) << ' '; std::cout << '\n';
  std::istringstream in("id,name,note\n1,\"Smith, J\",\"said \"\"hi\"\"\"\n2,Doe,\n"); for (auto& r : csv(in)) { std::cout << r.size(); for (auto& c : r) std::cout << std::setw(11) << std::left << ('[' + c + ']'); std::cout << '\n'; }
  std::string s = "x1 = 42; rate=3.5e2 ;y_2=x1"; std::regex re(R"((\w+)\s*=\s*([\w.]+))"); for (std::sregex_iterator it(s.begin(), s.end(), re), e; it != e; ++it) std::cout << (*it)[1] << "->" << it->str(2) << '@' << it->position() << ' '; std::cout << std::regex_replace(s, re, "$2:$1") << '\n';
  auto caesar = [](std::string t, int k) { std::transform(t.begin(), t.end(), t.begin(), [k](unsigned char c) -> char { if (!std::isalpha(c)) return c; char b = std::isupper(c) ? 'A' : 'a'; return char((c - b + k + 26) % 26 + b); }); return t; }; auto e = caesar("Hello, World", 3); std::cout << e << ' ' << caesar(e, -3) << '\n';
  std::map<char, std::vector<std::string_view>> by; for (std::size_t p = 0, q; p < text.size(); p = q + 1) { q = std::min(text.find(' ', p), text.size()); by[char(std::tolower(text[p]))].push_back(text.substr(p, q - p)); } for (auto& [c, v] : by) if (v.size() > 1) { std::cout << c << v.size(); for (auto x : v) std::cout << '/' << x; } std::cout << '\n' << diff({"a", "b", "c", "d"}, {"a", "x", "c", "d", "e"}) << '\n'; { std::ofstream f("t_b7.txt"); f << "one\ntwo\n\nfour" << std::endl; } std::ifstream f("t_b7.txt"); int n = 0; for (std::string l; std::getline(f, l); ++n) std::cout << n << l.size(); std::cout << std::quoted("a\"b"s) << std::hex << std::showbase << 255 << std::dec << std::showpos << 5 << '\n'; std::remove("t_b7.txt");
}

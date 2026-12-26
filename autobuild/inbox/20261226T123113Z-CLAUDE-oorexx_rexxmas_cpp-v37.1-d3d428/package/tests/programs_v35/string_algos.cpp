#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <functional>
#include <numeric>
#include <sstream>
#include <iomanip>
#include <optional>
#include <array>
#include <queue>
#include <stack>
#include <deque>
#include <list>
#include <unordered_map>
#include <unordered_set>
#include <variant>
#include <tuple>
#include <cmath>
#include <cstdint>
#include <stdexcept>
#include <type_traits>
#include <utility>
#include <cassert>
#include <climits>
#include <chrono>
std::vector<int> prefix(const std::string& p) { std::vector<int> f(p.size()); for (int i = 1, k = 0; i < static_cast<int>(p.size()); ++i) { while (k && p[i] != p[k]) k = f[k - 1]; if (p[i] == p[k]) ++k; f[i] = k; } return f; }
std::vector<std::size_t> find_all(const std::string& t, const std::string& p) { std::vector<std::size_t> out; auto f = prefix(p); int k = 0; for (std::size_t i = 0; i < t.size(); ++i) { while (k && t[i] != p[k]) k = f[k - 1]; if (t[i] == p[k]) ++k; if (k == static_cast<int>(p.size())) { out.push_back(i + 1 - p.size()); k = f[k - 1]; } } return out; }
int edit(std::string_view a, std::string_view b) { std::vector<int> row(b.size() + 1); std::iota(row.begin(), row.end(), 0); for (std::size_t i = 1; i <= a.size(); ++i) { int diag = std::exchange(row[0], static_cast<int>(i)); for (std::size_t j = 1; j <= b.size(); ++j) diag = std::exchange(row[j], std::min({row[j] + 1, row[j - 1] + 1, diag + (a[i - 1] != b[j - 1])})); } return row.back(); }
std::string caesar(std::string s, int k) { std::transform(s.begin(), s.end(), s.begin(), [k](unsigned char c) -> char { if (std::isupper(c)) return static_cast<char>('A' + (c - 'A' + k + 26) % 26); if (std::islower(c)) return static_cast<char>('a' + (c - 'a' + k + 26) % 26); return static_cast<char>(c); }); return s; }
int main() { for (auto p : find_all("abababcabab", "abab")) std::cout << p << ' '; std::cout << edit("kitten", "sitting") << edit("", "abc") << ' '; auto c = caesar("Hello, World", 3); std::cout << c << ' ' << caesar(c, -3) << ' '; std::string s = "the quick brown"; std::size_t pos = 0; int words = 0; while ((pos = s.find_first_not_of(' ', pos)) != std::string::npos) { ++words; s[pos] = static_cast<char>(std::toupper(s[pos])); pos = s.find(' ', pos); if (pos == std::string::npos) break; } std::cout << s << words << ' '; std::string r(s.rbegin(), s.rend()); r.erase(std::remove(r.begin(), r.end(), ' '), r.end()); std::cout << r << ' ' << s.compare(0, 3, "The") << s.rfind('q') << '\n'; }

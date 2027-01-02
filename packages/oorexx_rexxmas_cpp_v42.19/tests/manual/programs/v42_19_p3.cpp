// regex, string algorithms, template text engine, wrapping, edit distance, soundex
#include <algorithm>
#include <cctype>
#include <functional>
#include <iostream>
#include <iterator>
#include <map>
#include <numeric>
#include <regex>
#include <set>
#include <sstream>
#include <string>
#include <string_view>
#include <unordered_map>
#include <utility>
#include <vector>
using Dict = std::map<std::string, std::string, std::less<>>;
std::string render(const std::string& t, const Dict& d) { static const std::regex re(R"(\{\{\s*(\w+)(?:\|(\w+))?\s*\}\})"); std::string out; auto last = t.cbegin(); for (std::sregex_iterator i(t.begin(), t.end(), re), e; i != e; ++i) { const std::smatch& m = *i; out.append(last, m[0].first); auto it = d.find(m[1].str()); std::string v = it == d.end() ? "?" + m.str(1) : it->second; if (m[2].matched) { if (m[2] == "upper") std::transform(v.begin(), v.end(), v.begin(), [](unsigned char c) { return std::toupper(c); }); else if (m[2] == "rev") std::reverse(v.begin(), v.end()); } out += v; last = m[0].second; } return out.append(last, t.cend()); }
std::vector<std::string> wrap(std::string_view s, std::size_t w) { std::vector<std::string> r(1); for (std::size_t i = 0; i < s.size();) { while (i < s.size() && s[i] == ' ') ++i; std::size_t j = s.find(' ', i); if (j == std::string_view::npos) j = s.size(); auto word = s.substr(i, j - i); if (word.empty()) break; if (!r.back().empty() && r.back().size() + 1 + word.size() > w) r.emplace_back(); if (!r.back().empty()) r.back() += ' '; r.back() += word; i = j; } return r; }
std::string justify(const std::string& l, std::size_t w) { std::size_t gaps = std::count(l.begin(), l.end(), ' '); if (!gaps || l.size() >= w) return l; std::size_t extra = w - l.size(); std::string o; std::size_t g = 0; for (char c : l) { o += c; if (c == ' ') { o.append(extra / gaps + (g < extra % gaps), ' '); ++g; } } return o; }
std::size_t lev(std::string_view a, std::string_view b) { std::vector<std::size_t> row(b.size() + 1); std::iota(row.begin(), row.end(), 0u); for (std::size_t i = 1; i <= a.size(); ++i) { std::size_t diag = std::exchange(row[0], i); for (std::size_t j = 1; j <= b.size(); ++j) diag = std::exchange(row[j], std::min({row[j] + 1, row[j - 1] + 1, diag + (a[i - 1] != b[j - 1])})); } return row.back(); }
std::string soundex(const std::string& w) { static const std::string code = "01230120022455012623010202"; std::string r(1, char(std::toupper(w.at(0)))); char prev = code[std::tolower(w[0]) - 'a']; for (std::size_t i = 1; i < w.size() && r.size() < 4; ++i) { char c = char(std::tolower(w[i])); char k = code[c - 'a']; if (k != '0' && k != prev) r += k; if (c != 'h' && c != 'w') prev = k; } r.resize(4, '0'); return r; }
std::string lcs(const std::string& a, const std::string& b) { std::vector<std::vector<int>> t(a.size() + 1, std::vector<int>(b.size() + 1)); for (int i = int(a.size()) - 1; i >= 0; --i) for (int j = int(b.size()) - 1; j >= 0; --j) t[i][j] = a[i] == b[j] ? 1 + t[i + 1][j + 1] : std::max(t[i + 1][j], t[i][j + 1]); std::string r; for (std::size_t i = 0, j = 0; i < a.size() && j < b.size();) if (a[i] == b[j]) r += a[i], ++i, ++j; else if (t[i + 1][j] >= t[i][j + 1]) ++i; else ++j; return r; }
int main() {
  std::cout << render("Dear {{name}}, {{ thing|upper }} costs {{cost}}{{x}} {{name|rev}}{", {{"name", "Ann"}, {"thing", "tea"}, {"cost", "$1"}}) << '\n'; for (auto& l : wrap("the quick brown fox jumps over   the lazy dog and sleeps", 16)) std::cout << '|' << justify(l, 16) << "|\n";
  std::cout << lev("kitten", "sitting") << lev("", "abc") << lev("same", "same") << ' ' << soundex("Robert") << soundex("Rupert") << soundex("Ashcraft") << soundex("Tymczak") << soundex("Lee") << ' ' << lcs("AGGTAB", "GXTXAYB") << '\n';
  const std::string log = "2024-01-02 ERROR disk full (code=28)\n2024-01-02 INFO ok\n2024-01-03 ERROR net down (code=101)\n"; std::regex line(R"(^(\d{4})-(\d\d)-(\d\d) (ERROR|WARN) (.*?) \(code=(\d+)\)$)", std::regex::multiline); int total = 0; for (std::sregex_iterator i(log.begin(), log.end(), line), e; i != e; ++i) { total += std::stoi((*i)[6]); std::cout << (*i)[3] << ':' << (*i)[5] << '@' << i->position() << ' '; } std::cout << total << '\n';
  std::cout << std::regex_replace(std::string("a1b22c333"), std::regex("([a-z])(\\d+)"), "$2$1-") << ' ' << std::regex_replace("x  y   z", std::regex(" +"), " ") << ' ' << std::regex_match("user@example.org", std::regex(R"([\w.]+@[\w.]+\.\w{2,})")) << std::regex_search("nothing", std::regex("^thing")) << '\n'; std::regex sep("[,;]\\s*"); std::string csv = "a, b;c,d"; std::vector<std::string> parts(std::sregex_token_iterator(csv.begin(), csv.end(), sep, -1), {}); std::cout << parts.size() << parts[1] << parts.back() << '\n'; try { std::regex bad("(unclosed"); } catch (const std::regex_error& e) { std::cout << (e.code() == std::regex_constants::error_paren) << '\n'; }
  std::istringstream words("tar rat art cat act dog"); std::map<std::string, std::set<std::string>> an; for (std::string w; words >> w;) { auto k = w; std::sort(k.begin(), k.end()); an[k].insert(w); } for (auto& [k, s] : an) if (s.size() > 1) { std::cout << k << '='; std::copy(s.begin(), s.end(), std::ostream_iterator<std::string>(std::cout, " ")); } std::cout << '\n'; }

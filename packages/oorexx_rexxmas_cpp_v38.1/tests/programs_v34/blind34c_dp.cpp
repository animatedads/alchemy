#include <iostream>
#include <vector>
#include <string>
#include <algorithm>
#include <climits>
#include <map>
#include <functional>
int knap(const std::vector<int>& w, const std::vector<int>& v, int cap) { std::vector<int> dp(cap + 1); for (std::size_t i = 0; i < w.size(); ++i) for (int c = cap; c >= w[i]; --c) dp[c] = std::max(dp[c], dp[c - w[i]] + v[i]); return dp[cap]; }
std::string lcs(const std::string& a, const std::string& b) { std::vector<std::vector<int>> t(a.size() + 1, std::vector<int>(b.size() + 1, 0)); for (size_t i = 1; i <= a.size(); ++i) for (size_t j = 1; j <= b.size(); ++j) t[i][j] = a[i - 1] == b[j - 1] ? t[i - 1][j - 1] + 1 : std::max(t[i - 1][j], t[i][j - 1]); std::string r; for (size_t i = a.size(), j = b.size(); i && j;) { if (a[i - 1] == b[j - 1]) { r += a[i - 1]; --i; --j; } else if (t[i - 1][j] >= t[i][j - 1]) --i; else --j; } std::reverse(r.begin(), r.end()); return r; }
int edit(const std::string& a, const std::string& b) { std::vector<int> prev(b.size() + 1), cur(b.size() + 1); for (size_t j = 0; j < prev.size(); ++j) prev[j] = j; for (size_t i = 1; i <= a.size(); ++i) { cur[0] = i; for (size_t j = 1; j <= b.size(); ++j) cur[j] = std::min({prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (a[i - 1] != b[j - 1])}); std::swap(prev, cur); } return prev.back(); }
int coins(std::vector<int> c, int amt) { std::vector<int> d(amt + 1, INT_MAX); d[0] = 0; for (int a = 1; a <= amt; ++a) for (int x : c) if (x <= a && d[a - x] != INT_MAX) d[a] = std::min(d[a], d[a - x] + 1); return d[amt] == INT_MAX ? -1 : d[amt]; }
int main() { std::cout << knap({1, 3, 4, 5}, {1, 4, 5, 7}, 7) << ' ' << lcs("AGGTAB", "GXTXAYB") << ' ' << edit("kitten", "sitting") << ' ' << coins({1, 5, 10, 25}, 63) << coins({5}, 3) << '\n'; std::map<int, long long> memo; std::function<long long(int)> f = [&](int n) -> long long { if (n < 2) return n; if (auto it = memo.find(n); it != memo.end()) return it->second; return memo[n] = f(n - 1) + f(n - 2); }; std::cout << f(80) << ' ' << memo.size() << '\n'; }

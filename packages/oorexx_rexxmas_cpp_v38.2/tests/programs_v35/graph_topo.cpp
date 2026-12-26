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
class Graph { std::map<std::string, std::set<std::string>> out; public: Graph& edge(const std::string& a, const std::string& b) { out[a].insert(b); out.try_emplace(b); return *this; }
    std::optional<std::vector<std::string>> topo() const { std::map<std::string, int> in; for (const auto& [n, es] : out) { in.try_emplace(n, 0); for (const auto& e : es) ++in[e]; } std::priority_queue<std::string, std::vector<std::string>, std::greater<>> ready; for (const auto& [n, k] : in) if (k == 0) ready.push(n); std::vector<std::string> r; while (!ready.empty()) { auto n = ready.top(); ready.pop(); for (const auto& e : out.at(n)) if (--in[e] == 0) ready.push(e); r.push_back(std::move(n)); } if (r.size() != out.size()) return std::nullopt; return r; }
    std::vector<std::vector<std::string>> scc() const { std::map<std::string, int> idx, low; std::vector<std::string> st; std::set<std::string> on; std::vector<std::vector<std::string>> r; int t = 0; std::function<void(const std::string&)> go = [&](const std::string& v) { idx[v] = low[v] = t++; st.push_back(v); on.insert(v); for (const auto& w : out.at(v)) { if (!idx.count(w)) { go(w); low[v] = std::min(low[v], low[w]); } else if (on.count(w)) low[v] = std::min(low[v], idx[w]); } if (low[v] == idx[v]) { std::vector<std::string> c; std::string w; do { w = st.back(); st.pop_back(); on.erase(w); c.push_back(w); } while (w != v); std::sort(c.begin(), c.end()); r.push_back(c); } }; for (const auto& [n, _] : out) if (!idx.count(n)) go(n); return r; } };
int main() { Graph g; g.edge("shirt", "tie").edge("tie", "coat").edge("socks", "shoes").edge("trousers", "shoes").edge("shirt", "belt").edge("belt", "coat"); if (auto t = g.topo()) for (const auto& s : *t) std::cout << s << ' '; g.edge("coat", "shirt"); std::cout << g.topo().has_value() << ' '; for (const auto& c : g.scc()) { std::cout << '{'; for (std::size_t i = 0; i < c.size(); ++i) std::cout << (i ? "," : "") << c[i]; std::cout << '}'; } std::cout << '\n'; }

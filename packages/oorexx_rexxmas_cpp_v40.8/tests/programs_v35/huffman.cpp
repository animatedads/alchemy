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
struct Node { int w; char c; std::shared_ptr<Node> l, r; };
using P = std::shared_ptr<Node>;
P tree(const std::string& s) { std::map<char, int> f; for (char c : s) ++f[c]; auto cmp = [](const P& a, const P& b) { return a->w != b->w ? a->w > b->w : a->c > b->c; }; std::priority_queue<P, std::vector<P>, decltype(cmp)> q(cmp); for (auto [c, n] : f) q.push(std::make_shared<Node>(Node{n, c, nullptr, nullptr})); while (q.size() > 1) { P a = q.top(); q.pop(); P b = q.top(); q.pop(); q.push(std::make_shared<Node>(Node{a->w + b->w, std::min(a->c, b->c), a, b})); } return q.top(); }
void codes(const P& n, const std::string& pre, std::map<char, std::string>& out) { if (!n->l) { out[n->c] = pre.empty() ? "0" : pre; return; } codes(n->l, pre + '0', out); codes(n->r, pre + '1', out); }
std::string decode(const P& root, const std::string& bits) { std::string s; const Node* n = root.get(); for (char b : bits) { n = b == '0' ? n->l.get() : n->r.get(); if (!n->l) { s += n->c; n = root.get(); } } return s; }
int main() { std::string t = "abracadabra"; P root = tree(t); std::map<char, std::string> m; codes(root, "", m); std::string bits; for (char c : t) bits += m[c]; for (const auto& [c, b] : m) std::cout << c << '=' << b << ' '; std::cout << bits.size() << ' ' << decode(root, bits) << ' ' << root->w << ' ' << root.use_count() << root->l.use_count() << '\n'; }

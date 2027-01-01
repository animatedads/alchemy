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
class Trie {
    struct Node { std::array<std::unique_ptr<Node>, 26> next; int count = 0; bool end = false; };
    std::unique_ptr<Node> root = std::make_unique<Node>();
    static void walk(const Node& n, std::string& path, std::vector<std::string>& out) {
        if (n.end) out.push_back(path);
        for (std::size_t i = 0; i < n.next.size(); ++i) if (n.next[i]) { path.push_back(static_cast<char>('a' + i)); walk(*n.next[i], path, out); path.pop_back(); }
    }
public:
    void add(std::string_view w) { Node* n = root.get(); for (char c : w) { auto& slot = n->next[c - 'a']; if (!slot) slot = std::make_unique<Node>(); n = slot.get(); ++n->count; } n->end = true; }
    std::vector<std::string> complete(const std::string& prefix) const {
        const Node* n = root.get();
        for (char c : prefix) { n = n->next[c - 'a'].get(); if (!n) return {}; }
        std::string path = prefix; std::vector<std::string> out; walk(*n, path, out); return out;
    }
    int starting(const std::string& p) const { const Node* n = root.get(); for (char c : p) if (!(n = n->next[c - 'a'].get())) return 0; return n->count; }
};
int main() { Trie t; for (auto w : {"car", "card", "care", "cat", "dog", "do"}) t.add(w); for (const auto& w : t.complete("car")) std::cout << w << ' '; std::cout << t.starting("ca") << ' ' << t.complete("x").size() << ' ' << t.starting("dog") << '\n'; }

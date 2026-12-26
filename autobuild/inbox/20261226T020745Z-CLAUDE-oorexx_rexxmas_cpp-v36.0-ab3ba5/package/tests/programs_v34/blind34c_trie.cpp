#include <iostream>
#include <array>
#include <memory>
#include <string>
#include <vector>
class Trie { struct Node { std::array<std::unique_ptr<Node>, 26> kids{}; bool end = false; int pass = 0; }; std::unique_ptr<Node> root = std::make_unique<Node>();
  void collect(const Node& n, std::string& cur, std::vector<std::string>& out) const { if (n.end) out.push_back(cur); for (std::size_t i = 0; i < n.kids.size(); ++i) if (n.kids[i]) { cur.push_back(static_cast<char>('a' + i)); collect(*n.kids[i], cur, out); cur.pop_back(); } }
public: void add(const std::string& w) { Node* n = root.get(); for (char c : w) { auto& k = n->kids[c - 'a']; if (!k) k = std::make_unique<Node>(); n = k.get(); ++n->pass; } n->end = true; }
  std::vector<std::string> with(const std::string& p) const { const Node* n = root.get(); for (char c : p) { n = n->kids[c - 'a'].get(); if (!n) return {}; } std::vector<std::string> out; std::string cur = p; collect(*n, cur, out); return out; }
  int count(const std::string& p) const { const Node* n = root.get(); for (char c : p) if (!(n = n->kids[c - 'a'].get())) return 0; return n->pass; } };
int main() { Trie t; for (auto w : {"car", "card", "care", "cat", "dog", "do"}) t.add(w); for (auto& s : t.with("car")) std::cout << s << ' '; std::cout << t.count("ca") << t.count("do") << t.count("x") << t.with("zz").size() << '\n'; }

#include <iostream>
#include <map>
#include <memory>
#include <queue>
#include <string>
#include <vector>
struct Node { char c; int f; int order; std::shared_ptr<Node> l, r; bool leaf() const { return !l && !r; } }; using NP = std::shared_ptr<Node>; struct More { bool operator()(const NP& a, const NP& b) const { return a->f != b->f ? a->f > b->f : a->order > b->order; } };
void walk(const NP& n, const std::string& p, std::map<char, std::string>& m) { if (n->leaf()) { m[n->c] = p.empty() ? "0" : p; return; } walk(n->l, p + '0', m); walk(n->r, p + '1', m); }
int main() { std::string s = "abracadabra alakazam"; std::map<char, int> f; for (char c : s) ++f[c]; std::priority_queue<NP, std::vector<NP>, More> q; int k = 0; for (auto [c, n] : f) q.push(std::make_shared<Node>(Node{c, n, k++, nullptr, nullptr})); while (q.size() > 1) { NP a = q.top(); q.pop(); NP b = q.top(); q.pop(); q.push(std::make_shared<Node>(Node{'\0', a->f + b->f, k++, a, b})); } NP root = q.top(); std::map<char, std::string> code; walk(root, "", code); std::string bits; for (char c : s) bits += code[c]; std::cout << bits.size() << ' ' << code['a'] << ' ' << code.size() << '\n'; std::string out; const Node* n = root.get(); for (char b : bits) { n = b == '0' ? n->l.get() : n->r.get(); if (n->leaf()) { out += n->c; n = root.get(); } } std::cout << out << (out == s) << '\n'; }

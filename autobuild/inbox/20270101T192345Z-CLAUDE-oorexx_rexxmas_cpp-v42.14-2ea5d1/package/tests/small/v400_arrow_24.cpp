 struct Node { int val = 0; std::vector<int> next; int degree() const { return next.size(); } };
int main(){ std::unordered_map<int, Node> g; g[1].next.push_back(2); g[2].val = 5; auto it = g.find(1); std::cout << it->second.next.size() << g.find(2)->second.val << it->second.degree() << '\n'; return 0; }

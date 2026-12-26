#include <iostream>
#include <memory>
#include <vector>
#include <string>
struct Node : std::enable_shared_from_this<Node> { std::string n; std::weak_ptr<Node> parent; std::vector<std::shared_ptr<Node>> kids; explicit Node(std::string s) : n(std::move(s)) {} ~Node() { std::cout << "~" << n << ' '; }
  std::shared_ptr<Node> add(std::string s) { auto k = std::make_shared<Node>(std::move(s)); k->parent = shared_from_this(); kids.push_back(k); return k; }
  std::string path() const { if (auto p = parent.lock()) return p->path() + "/" + n; return n; } };
int main() {
  std::weak_ptr<Node> w; { auto root = std::make_shared<Node>("root"); auto a = root->add("a"); auto b = a->add("b"); w = b; std::cout << b->path() << ' ' << root.use_count() << a.use_count() << b.use_count() << '\n'; a.reset(); root->kids.clear(); std::cout << (b->parent.expired() ? "orphan" : "kept") << '\n'; }
  std::cout << w.expired() << '\n'; std::shared_ptr<int> p(new int(5), [](int* q) { std::cout << "del" << *q << '\n'; delete q; }); auto q = p; p.reset(); std::cout << *q << q.use_count() << '\n';
}

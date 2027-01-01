#include <iostream>
#include <string>
#include <vector>
#include <memory>
struct Drawable { virtual void draw(std::ostream&, int depth = 0) const = 0; virtual ~Drawable() = default; };
struct Named { std::string name; explicit Named(std::string n) : name(std::move(n)) {} virtual ~Named() = default; };
struct Leaf : Named, Drawable { using Named::Named; void draw(std::ostream& o, int depth) const override { o << std::string(depth * 2, ' ') << name << '\n'; } };
struct Group : public Named, public Drawable { std::vector<std::shared_ptr<Drawable>> kids; explicit Group(const std::string& n) : Named("[" + n + "]") {}
  Group& add(std::shared_ptr<Drawable> d) { kids.push_back(std::move(d)); return *this; }
  void draw(std::ostream& o, int depth) const override { o << std::string(depth * 2, ' ') << name << '\n'; for (const auto& k : kids) k->draw(o, depth + 1); } };
int main() { auto g = std::make_shared<Group>("top"); auto in = std::make_shared<Group>("in"); in->add(std::make_shared<Leaf>("x")).add(std::make_shared<Leaf>("y")); g->add(in).add(std::make_shared<Leaf>("z")); const Drawable& d = *g; d.draw(std::cout);
  Named* n = in.get(); std::cout << n->name << ' ' << (dynamic_cast<Drawable*>(n) != nullptr) << ' ' << in.use_count() << '\n'; }

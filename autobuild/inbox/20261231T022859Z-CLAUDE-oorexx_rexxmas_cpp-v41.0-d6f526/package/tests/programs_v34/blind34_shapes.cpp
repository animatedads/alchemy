#include <iostream>
#include <memory>
#include <vector>
#include <string>
#include <algorithm>
#include <numeric>
struct Shape { virtual ~Shape() = default; virtual double area() const = 0; virtual std::string name() const { return "shape"; } };
struct Circle final : Shape { explicit Circle(double r) : r(r) {} double area() const override { return 3.14159 * r * r; } std::string name() const override { return "circle"; } double r; };
struct Rect : Shape { Rect(double w, double h) : w(w), h(h) {} double area() const override { return w * h; } std::string name() const override { return "rect"; } double w, h; };
struct Square : Rect { explicit Square(double s) : Rect(s, s) {} std::string name() const override { return "square/" + Rect::name(); } };
int main() {
  std::vector<std::unique_ptr<Shape>> v;
  v.push_back(std::make_unique<Circle>(1.5)); v.emplace_back(new Rect(2, 3)); v.push_back(std::make_unique<Square>(2));
  std::sort(v.begin(), v.end(), [](const auto& a, const auto& b) { return a->area() < b->area(); });
  for (const auto& s : v) std::cout << s->name() << ' ' << s->area() << '\n';
  double total = std::accumulate(v.begin(), v.end(), 0.0, [](double t, const auto& s) { return t + s->area(); });
  std::cout << total << '\n';
  if (auto* r = dynamic_cast<Rect*>(v[0].get())) std::cout << "rect " << r->w << '\n';
  auto it = std::find_if(v.begin(), v.end(), [](const auto& s) { return s->name() == "circle"; });
  std::cout << (it - v.begin()) << '\n';
}

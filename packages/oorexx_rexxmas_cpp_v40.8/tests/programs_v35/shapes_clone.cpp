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
class Shape { protected: std::string tag; public: explicit Shape(std::string t) : tag(std::move(t)) {} virtual ~Shape() { std::cout << '~' << tag << ' '; } virtual double area() const = 0; virtual std::unique_ptr<Shape> clone() const = 0; virtual void scale(double k) = 0; const std::string& name() const { return tag; } };
template <class D> class Cloner : public Shape { public: using Shape::Shape; std::unique_ptr<Shape> clone() const override { return std::make_unique<D>(static_cast<const D&>(*this)); } };
class Rect final : public Cloner<Rect> { double w, h; public: Rect(double a, double b) : Cloner("rect"), w(a), h(b) {} double area() const override { return w * h; } void scale(double k) override { w *= k; h *= k; } };
class Disc final : public Cloner<Disc> { double r; public: explicit Disc(double q) : Cloner("disc"), r(q) {} double area() const override { return 3.0 * r * r; } void scale(double k) override { r *= k; tag += "*"; } };
int main() { std::vector<std::unique_ptr<Shape>> v; v.push_back(std::make_unique<Rect>(2, 3)); v.push_back(std::make_unique<Disc>(2)); std::vector<std::unique_ptr<Shape>> w; for (const auto& s : v) { w.push_back(s->clone()); w.back()->scale(2); } std::sort(w.begin(), w.end(), [](const auto& a, const auto& b) { return a->area() > b->area(); }); for (const auto& s : v) std::cout << s->name() << s->area() << ' '; for (const auto& s : w) std::cout << s->name() << s->area() << ' '; v.clear(); std::cout << "| "; auto* d = dynamic_cast<Disc*>(w[0].get()); std::cout << (d != nullptr) << (dynamic_cast<Rect*>(w[0].get()) == nullptr) << '\n'; }

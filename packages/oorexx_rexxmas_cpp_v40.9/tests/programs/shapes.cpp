#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <sstream>
#include <iomanip>
#include <stdexcept>
#include <queue>
#include <stack>
#include <functional>
#include <numeric>
#include <optional>
#include <cmath>
class Shape { public: virtual ~Shape() {} virtual double area() const = 0; virtual std::string name() const { return "shape"; } };
class Circle : public Shape { double r; public: explicit Circle(double x) : r(x) {} double area() const override { return 3.14159 * r * r; } std::string name() const override { return "circle"; } };
class Rect : public Shape { protected: double w, h; public: Rect(double a, double b) : w(a), h(b) {} double area() const override { return w * h; } };
class Square : public Rect { public: Square(double s) : Rect(s, s) {} std::string name() const override { return "square"; } };
int main() { std::vector<std::unique_ptr<Shape>> v; v.push_back(std::make_unique<Circle>(2)); v.push_back(std::make_unique<Rect>(2, 3)); v.push_back(std::make_unique<Square>(4)); double t = 0; for (const auto& s : v) { std::cout << s->name() << " " << s->area() << "\n"; t += s->area(); } std::cout << t << "\n"; return 0; }

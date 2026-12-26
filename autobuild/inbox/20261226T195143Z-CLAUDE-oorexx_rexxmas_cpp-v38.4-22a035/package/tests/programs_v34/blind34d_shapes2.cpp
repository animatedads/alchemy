#include <iostream>
#include <map>
#include <memory>
#include <string>
#include <functional>
#include <vector>
#include <cmath>
class Shape { public: virtual ~Shape() = default; virtual double area() const = 0; virtual double perimeter() const = 0; virtual void scale(double k) = 0; virtual std::unique_ptr<Shape> clone() const = 0; virtual const char* kind() const noexcept { return "shape"; } };
class Circle : public Shape { protected: double r; public: Circle(double r = 1) : r{r} {} double area() const override { return M_PI * r * r; } double perimeter() const override { return 2 * M_PI * r; } void scale(double k) override { r *= k; } std::unique_ptr<Shape> clone() const override { return std::make_unique<Circle>(*this); } const char* kind() const noexcept override { return "circle"; } };
class Poly : public Shape { protected: std::vector<double> s; public: explicit Poly(std::vector<double> v) : s(std::move(v)) {} double perimeter() const override { double p = 0; for (double x : s) p += x; return p; } void scale(double k) override { for (auto& x : s) x *= k; } };
class Tri final : public Poly { public: Tri(double a, double b, double c) : Poly({a, b, c}) {} double area() const override { double p = perimeter() / 2; return std::sqrt(p * (p - s[0]) * (p - s[1]) * (p - s[2])); } std::unique_ptr<Shape> clone() const override { return std::make_unique<Tri>(*this); } };
using Maker = std::function<std::unique_ptr<Shape>(const std::vector<double>&)>;
int main() { std::map<std::string, Maker> reg; reg["circle"] = [](const std::vector<double>& a) { return std::make_unique<Circle>(a.at(0)); }; reg["tri"] = [](const std::vector<double>& a) { return std::make_unique<Tri>(a.at(0), a.at(1), a.at(2)); };
  std::vector<std::unique_ptr<Shape>> all; all.push_back(reg.at("circle")({2})); all.push_back(reg.at("tri")({3, 4, 5})); all.push_back(all[1]->clone()); all.back()->scale(2); for (const auto& s : all) std::cout << s->kind() << ' ' << s->area() << ' ' << s->perimeter() << '\n'; try { reg.at("hex")({1}); } catch (const std::out_of_range&) { std::cout << "no hex\n"; } try { reg["tri"]({1}); } catch (const std::exception&) { std::cout << "short\n"; } }

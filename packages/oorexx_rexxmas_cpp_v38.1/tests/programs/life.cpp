#include <iostream>
#include <vector>
#include <memory>
#include <string>
struct R { int i; R(int k) : i(k) {} ~R() { std::cout << "~" << i; } };
struct Two { R a, b; std::unique_ptr<R> p; Two() : a(1), b(2), p(std::make_unique<R>(3)) {} ~Two() { std::cout << "T"; } };
std::shared_ptr<R> mk(int k) { auto p = std::make_shared<R>(k); return p; }
std::vector<int> v3() { std::vector<int> v{1, 2, 3}; return v; }
int f(const char*) { return 1; }
int f(const std::string&) { return 2; }
int f(double) { return 3; }
int f(int) { return 4; }
int main() {
  { Two t; std::cout << "x"; } std::cout << "\n";
  { auto p = mk(5); std::vector<std::shared_ptr<R>> v; v.push_back(p); v.push_back(mk(6)); std::cout << p.use_count(); p.reset(); std::cout << "|"; } std::cout << "\n";
  { std::vector<std::unique_ptr<R>> v; v.push_back(std::make_unique<R>(7)); auto q = std::make_unique<R>(8); v.push_back(std::move(q)); std::cout << (q ? 1 : 0) << v[1]->i; } std::cout << "\n";
  std::string s = "z"; std::cout << f("a") << f(s) << f(1.5) << f(2) << f('c') << v3().size() << "\n"; return 0; }

#include <iostream>
#include <string>
#include <cctype>
#include <stdexcept>
class Parser {
  std::string s; size_t p = 0;
  char peek() const { return p < s.size() ? s[p] : '\0'; }
  void ws() { while (std::isspace(static_cast<unsigned char>(peek()))) ++p; }
  double factor() {
    ws();
    if (peek() == '-') { ++p; return -factor(); }
    if (peek() == '(') { ++p; double v = expr(); ws(); if (peek() != ')') throw std::runtime_error("expected )"); ++p; return v; }
    size_t start = p;
    while (std::isdigit(static_cast<unsigned char>(peek())) || peek() == '.') ++p;
    if (start == p) throw std::runtime_error(std::string("unexpected '") + peek() + "' at " + std::to_string(p));
    return std::stod(s.substr(start, p - start));
  }
  double term() { double v = factor(); for (;;) { ws(); if (peek() == '*') { ++p; v *= factor(); } else if (peek() == '/') { ++p; double d = factor(); if (d == 0) throw std::domain_error("div0"); v /= d; } else return v; } }
public:
  explicit Parser(std::string t) : s(std::move(t)) {}
  double expr() { double v = term(); for (;;) { ws(); if (peek() == '+') { ++p; v += term(); } else if (peek() == '-') { ++p; v -= term(); } else return v; } }
};
int main() {
  for (const char* e : {"1 + 2 * 3", "(1+2)*3 - -4", "10 / 4 / 5", "2 * (3 + ", "1/0", "7 $ 2", "x"}) {
    try { std::cout << e << " = " << Parser(e).expr() << "\n"; }
    catch (const std::domain_error& x) { std::cout << "domain " << x.what() << "\n"; }
    catch (const std::exception& x) { std::cout << "error " << x.what() << "\n"; }
  }
}

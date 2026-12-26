#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
#include <exception>
struct Guard { std::string n; explicit Guard(std::string s) : n(std::move(s)) { std::cout << '+' << n; } ~Guard() { std::cout << '-' << n; } };
class ParseError : public std::runtime_error { int line_; public: ParseError(const std::string& m, int l) : std::runtime_error(m + " at line " + std::to_string(l)), line_(l) {} int line() const { return line_; } };
int depth(int n) { Guard g(std::to_string(n)); if (n == 0) throw ParseError("bottom", 42); return depth(n - 1) + 1; }
int safe(int a, int b) try { if (b == 0) throw std::invalid_argument("b"); return a / b; } catch (const std::invalid_argument& e) { std::cout << "bad " << e.what() << ' '; return -1; }
void nested() { try { try { throw std::out_of_range("inner"); } catch (const std::exception&) { std::throw_with_nested(std::runtime_error("outer")); } } catch (const std::runtime_error& e) { std::cout << e.what(); try { std::rethrow_if_nested(e); } catch (const std::exception& i) { std::cout << '<' << i.what(); } } }
int main() { try { depth(2); } catch (const ParseError& e) { std::cout << ' ' << e.what() << ' ' << e.line() << '\n'; } std::cout << safe(7, 2) << safe(1, 0) << '\n'; std::exception_ptr p; try { throw std::string("saved"); } catch (...) { p = std::current_exception(); } try { std::rethrow_exception(p); } catch (const std::string& s) { std::cout << s << '\n'; } nested(); std::cout << '\n'; auto f = []() noexcept { return 1; }; std::cout << noexcept(f()) << '\n'; }

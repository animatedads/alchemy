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
struct Value; using Array = std::vector<Value>; using Object = std::map<std::string, Value>;
struct Value { std::variant<std::nullptr_t, bool, double, std::string, Array, Object> v; };
class Parser {
    const std::string& s; std::size_t i = 0;
    void ws() { while (i < s.size() && std::isspace(static_cast<unsigned char>(s[i]))) ++i; }
    char peek() { ws(); if (i >= s.size()) throw std::runtime_error("unexpected end"); return s[i]; }
    void eat(char c) { if (peek() != c) throw std::runtime_error(std::string("expected ") + c + " at " + std::to_string(i)); ++i; }
    std::string str() { eat('"'); std::string r; while (s.at(i) != '"') r += s[i++]; ++i; return r; }
public:
    explicit Parser(const std::string& t) : s(t) {}
    Value parse() {
        switch (peek()) {
        case '{': { Object o; eat('{'); if (peek() != '}') do { auto k = str(); eat(':'); o.emplace(k, parse()); } while (peek() == ',' && ++i); eat('}'); return {o}; }
        case '[': { Array a; eat('['); if (peek() != ']') do a.push_back(parse()); while (peek() == ',' && ++i); eat(']'); return {a}; }
        case '"': return {str()}; case 't': i += 4; return {true}; case 'f': i += 5; return {false}; case 'n': i += 4; return {nullptr};
        default: { std::size_t n; double d = std::stod(s.substr(i), &n); i += n; return {d}; } }
    }
};
void print(const Value& v) {
    struct { void operator()(std::nullptr_t) const { std::cout << "null"; } void operator()(bool b) const { std::cout << (b ? "true" : "false"); } void operator()(double d) const { std::cout << d; } void operator()(const std::string& s) const { std::cout << '"' << s << '"'; }
        void operator()(const Array& a) const { std::cout << '['; for (std::size_t k = 0; k < a.size(); ++k) { if (k) std::cout << ','; print(a[k]); } std::cout << ']'; }
        void operator()(const Object& o) const { std::cout << '{'; bool first = true; for (auto& [k, x] : o) { if (!std::exchange(first, false)) std::cout << ','; std::cout << k << ':'; print(x); } std::cout << '}'; } } vis;
    std::visit(vis, v.v);
}
int main() { std::string t = R"({"b":[1,2.5,{"x":null}],"a":true,"s":"hi","e":[]})"; print(Parser(t).parse()); std::cout << '\n'; std::string bad = "[1,2"; try { Parser(bad).parse(); } catch (const std::exception& e) { std::cout << e.what() << '\n'; } }

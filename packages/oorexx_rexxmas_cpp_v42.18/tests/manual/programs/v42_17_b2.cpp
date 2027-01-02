// JSON value, parser, writer, path access
#include <charconv>
#include <cmath>
#include <initializer_list>
#include <iomanip>
#include <iostream>
#include <map>
#include <memory>
#include <sstream>
#include <stdexcept>
#include <string>
#include <variant>
#include <vector>
class Json {
public:
  using Arr = std::vector<Json>; using Obj = std::map<std::string, Json, std::less<>>;
private:
  std::variant<std::nullptr_t, bool, double, std::string, Arr, Obj> v_;
  struct Parser { const std::string& s; std::size_t i = 0;
    [[noreturn]] void bad(const char* m) const { throw std::runtime_error(std::string(m) + " @" + std::to_string(i)); }
    void ws() { while (i < s.size() && (s[i] == ' ' || s[i] == '\n' || s[i] == '\t')) ++i; }
    char peek() { ws(); return i < s.size() ? s[i] : '\0'; } void take(char c) { if (peek() != c) bad("unexpected"); ++i; }
    std::string str() { take('"'); std::string o; while (i < s.size() && s[i] != '"') { char c = s[i++]; if (c == '\\') { switch (c = s[i++]) { case 'n': c = '\n'; break; case 't': c = '\t'; break; case 'u': { unsigned u = std::stoul(s.substr(i, 4), nullptr, 16); i += 4; if (u < 0x80) o += char(u); else { o += char(0xC0 | u >> 6); o += char(0x80 | (u & 63)); } continue; } default: break; } } o += c; } if (i >= s.size()) bad("open string"); ++i; return o; }
    Json value() { switch (peek()) { case '{': { Obj o; take('{'); if (peek() != '}') do { auto k = (ws(), str()); take(':'); o.insert_or_assign(std::move(k), value()); } while (peek() == ',' && ++i); take('}'); return o; } case '[': { Arr a; take('['); if (peek() != ']') do a.push_back(value()); while (peek() == ',' && ++i); take(']'); return a; } case '"': return str(); case 't': return word("true", true); case 'f': return word("false", false); case 'n': return word("null", nullptr); default: { double d{}; auto r = std::from_chars(s.data() + i, s.data() + s.size(), d); if (r.ec != std::errc()) bad("value expected"); i = r.ptr - s.data(); return d; } } }
    Json word(const std::string& w, Json j) { if (s.compare(i, w.size(), w)) bad("word"); i += w.size(); return j; } };
public:
  Json() : v_(nullptr) {} Json(std::nullptr_t) : Json() {} Json(bool b) : v_(b) {} Json(double d) : v_(d) {} Json(int n) : v_(double(n)) {} Json(const char* s) : v_(std::string(s)) {} Json(std::string s) : v_(std::move(s)) {} Json(Arr a) : v_(std::move(a)) {} Json(Obj o) : v_(std::move(o)) {}
  static Json parse(const std::string& s) { Parser p{s}; Json j = p.value(); if (p.peek()) p.bad("trailing"); return j; }
  Json& operator[](const std::string& k) { if (std::holds_alternative<std::nullptr_t>(v_)) v_ = Obj{}; return std::get<Obj>(v_)[k]; } Json& operator[](std::size_t i) { return std::get<Arr>(v_).at(i); }
  template <class T> const T& as() const { return std::get<T>(v_); } friend bool operator==(const Json&, const Json&) = default;
  std::size_t size() const { return std::visit([](const auto& x) -> std::size_t { using T = std::decay_t<decltype(x)>; if constexpr (std::is_same_v<T, Arr> || std::is_same_v<T, Obj>) return x.size(); else return 1; }, v_); }
  void write(std::ostream& o, int in = -1, int lv = 0) const { auto nl = [&](int l) { if (in >= 0) o << '\n' << std::string(l * in, ' '); };
    struct V { std::ostream& o; int in, lv; decltype(nl)& nl; void operator()(std::nullptr_t) { o << "null"; } void operator()(bool b) { o << std::boolalpha << b; } void operator()(double d) { o << d; } void operator()(const std::string& s) { o << std::quoted(s); }
      void operator()(const Arr& a) { o << '['; for (std::size_t i = 0; i < a.size(); ++i) { if (i) o << ','; nl(lv + 1); a[i].write(o, in, lv + 1); } if (!a.empty()) nl(lv); o << ']'; }
      void operator()(const Obj& m) { o << '{'; const char* sep = ""; for (auto& [k, v] : m) { o << sep; sep = ","; nl(lv + 1); o << std::quoted(k) << (in >= 0 ? ": " : ":"); v.write(o, in, lv + 1); } if (!m.empty()) nl(lv); o << '}'; } };
    std::visit(V{o, in, lv, nl}, v_); }
  friend std::ostream& operator<<(std::ostream& o, const Json& j) { j.write(o); return o; }
};
int main() {
  auto j = Json::parse(R"( {"name":"caf\u00e9 \"x\"", "n":[1,2.5,-3e2,[]], "ok":true, "none":null, "o":{"b":{},"a":"\t"}} )"); std::cout << j << '\n' << j.size() << j["n"].size() << '\n';
  j["n"][1] = "two"; j["new"]["deep"] = Json::Arr{1, false, nullptr, "s"}; j["n"][0].as<double>(); j.write(std::cout, 2); std::cout << '\n'; std::ostringstream o; o << j; std::cout << (Json::parse(o.str()) == j) << '\n';
  for (const char* b : {"[1,2", "{\"a\" 1}", "nul", "[1] x", "\"abc"}) try { Json::parse(b); std::cout << "?"; } catch (const std::exception& e) { std::cout << e.what() << '\n'; }
}

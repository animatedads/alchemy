#include <iostream>
#include <map>
#include <memory>
#include <string>
#include <variant>
#include <vector>
struct Json; using Array = std::vector<Json>; using Object = std::map<std::string, Json>;
struct Json { std::variant<std::nullptr_t, bool, double, std::string, std::shared_ptr<Array>, std::shared_ptr<Object>> v; Json() : v(nullptr) {} Json(bool b) : v(b) {} Json(double d) : v(d) {} Json(int i) : v(static_cast<double>(i)) {} Json(const char* s) : v(std::string(s)) {} Json(Array a) : v(std::make_shared<Array>(std::move(a))) {} Json(Object o) : v(std::make_shared<Object>(std::move(o))) {} };
void write(std::ostream& os, const Json& j) { switch (j.v.index()) { case 0: os << "null"; break; case 1: os << (std::get<bool>(j.v) ? "true" : "false"); break; case 2: os << std::get<double>(j.v); break; case 3: os << '"' << std::get<std::string>(j.v) << '"'; break; case 4: { os << '['; bool first = true; for (const auto& e : *std::get<4>(j.v)) { if (!first) os << ','; first = false; write(os, e); } os << ']'; break; } case 5: { os << '{'; bool first = true; for (const auto& [k, e] : *std::get<5>(j.v)) { if (!first) os << ','; first = false; os << '"' << k << "\":"; write(os, e); } os << '}'; } } }
int main() { Object o; o["name"] = "x"; o["n"] = 3; o["pi"] = 3.5; o["ok"] = true; o["none"] = Json(); o["list"] = Array{1, "two", Array{}, false}; Json j(o); write(std::cout, j); std::cout << '\n'; }

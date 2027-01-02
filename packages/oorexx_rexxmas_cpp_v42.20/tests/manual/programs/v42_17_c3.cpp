// text adventure state machine with std::variant, overloads and string handling
#include <algorithm>
#include <cctype>
#include <charconv>
#include <iostream>
#include <map>
#include <set>
#include <sstream>
#include <string>
#include <string_view>
#include <variant>
#include <vector>
namespace cmd { struct Go { char dir; }; struct Take { std::string what; }; struct Say { std::string text; int times = 1; }; struct Quit {}; struct Bad { std::string why; }; }
using Command = std::variant<cmd::Go, cmd::Take, cmd::Say, cmd::Quit, cmd::Bad>;
template <class... F> struct overloaded : F... { using F::operator()...; }; template <class... F> overloaded(F...) -> overloaded<F...>;
std::string_view trim(std::string_view s) { while (!s.empty() && std::isspace(static_cast<unsigned char>(s.front()))) s.remove_prefix(1); while (!s.empty() && std::isspace(static_cast<unsigned char>(s.back()))) s.remove_suffix(1); return s; }
std::vector<std::string_view> split(std::string_view s, char c) { std::vector<std::string_view> out; for (std::size_t p; (p = s.find(c)) != s.npos; s.remove_prefix(p + 1)) if (p) out.push_back(s.substr(0, p)); if (!s.empty()) out.push_back(s); return out; }
Command parse(std::string_view line) {
  auto w = split(trim(line), ' '); if (w.empty()) return cmd::Bad{"nothing"}; std::string verb(w[0]); std::transform(verb.begin(), verb.end(), verb.begin(), [](unsigned char c) { return std::tolower(c); });
  if (verb == "go" && w.size() == 2 && std::string_view("nsew").find(w[1][0]) != std::string_view::npos) return cmd::Go{w[1][0]}; if (verb == "take" && w.size() > 1) return cmd::Take{std::string(w[1])};
  if (verb == "say" && w.size() > 1) { int n = 1; auto last = w.back(); auto [p, ec] = std::from_chars(last.data(), last.data() + last.size(), n); if (ec == std::errc{} && p == last.data() + last.size()) w.pop_back(); else n = 1; std::string t; for (std::size_t i = 1; i < w.size(); ++i) (t += i > 1 ? " " : "") += w[i]; return cmd::Say{std::move(t), n}; }
  if (verb == "quit") return cmd::Quit{}; return cmd::Bad{"what is \"" + verb + "\"?"}; }
class World { int x_ = 0, y_ = 0; std::multiset<std::string> bag_; std::map<std::pair<int, int>, std::vector<std::string>> items_{{{0, 0}, {"lamp"}}, {{1, 0}, {"key", "coin", "coin"}}}; bool over_ = false;
public: bool over() const noexcept { return over_; }
  std::string operator()(const cmd::Go& g) { switch (g.dir) { case 'n': ++y_; break; case 's': --y_; break; case 'e': ++x_; break; default: --x_; } std::ostringstream o; o << '(' << x_ << ',' << y_ << ')'; if (auto it = items_.find({x_, y_}); it != items_.end() && !it->second.empty()) { o << " you see"; for (const char* sep = " "; auto& i : it->second) { o << sep << i; sep = ", "; } } return o.str(); }
  std::string operator()(const cmd::Take& t) { auto& here = items_[{x_, y_}]; if (auto i = std::find(here.begin(), here.end(), t.what); i != here.end()) { bag_.insert(std::move(*i)); here.erase(i); return "taken, " + std::to_string(bag_.count(t.what)) + " of " + std::to_string(bag_.size()); } return "no " + t.what; }
  std::string operator()(const cmd::Say& s) { std::string r; for (int i = s.times; i-- > 0;) r += s.text + (i ? "-" : "!"); return r; } std::string operator()(cmd::Quit) { over_ = true; return "bye"; } std::string operator()(const cmd::Bad& b) { return "? " + b.why; } };
int main() {
  std::istringstream in("go n\n  TAKE lamp\ngo s\ntake lamp\ngo e\ntake coin\ntake coin\ntake coin\ngo x\nsay hi there 3\nsay 12x\n\ndance\nquit\ngo n\n"); World w; int n = 0; std::map<std::size_t, int> kinds;
  for (std::string line; !w.over() && std::getline(in, line); ++n) { Command c = parse(line); ++kinds[c.index()]; std::cout << std::visit(w, c) << '\n'; } std::cout << n << '\n';
  for (auto [k, v] : kinds) std::cout << k << ':' << v << ' '; std::cout << '\n'; Command c = cmd::Say{"x"}; std::cout << std::visit(overloaded{[](const cmd::Say& s) { return s.times; }, [](const auto&) { return -1; }}, c) << std::holds_alternative<cmd::Quit>(c) << (std::get_if<cmd::Say>(&c)->text) << '\n';
}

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
class Plugin { public: virtual ~Plugin() = default; virtual std::string name() const = 0; virtual int run(int) = 0; };
class Registry {
    using Maker = std::function<std::unique_ptr<Plugin>()>; std::map<std::string, Maker, std::less<>> makers;
public:
    static Registry& instance() { static Registry r; return r; }
    bool add(std::string n, Maker m) { return makers.try_emplace(std::move(n), std::move(m)).second; }
    std::unique_ptr<Plugin> make(std::string_view n) const { auto it = makers.find(n); return it == makers.end() ? nullptr : it->second(); }
    std::vector<std::string> names() const { std::vector<std::string> v; std::transform(makers.begin(), makers.end(), std::back_inserter(v), [](const auto& p) { return p.first; }); return v; }
};
template <class P> struct Register { explicit Register(const char* n) { ok = Registry::instance().add(n, [] { return std::make_unique<P>(); }); } bool ok; };
struct Twice : Plugin { std::string name() const override { return "twice"; } int run(int x) override { return 2 * x; } }; static Register<Twice> r1("twice");
struct Count : Plugin { int n = 0; std::string name() const override { return "count"; } int run(int) override { return ++n; } }; static Register<Count> r2("count"); static Register<Twice> r3("count");
int main() {
    for (auto& n : Registry::instance().names()) { auto p = Registry::instance().make(n); std::cout << p->name() << ' ' << p->run(21) << p->run(4) << '\n'; }
    std::cout << r1.ok << r2.ok << r3.ok << (Registry::instance().make("none") == nullptr) << '\n';
}

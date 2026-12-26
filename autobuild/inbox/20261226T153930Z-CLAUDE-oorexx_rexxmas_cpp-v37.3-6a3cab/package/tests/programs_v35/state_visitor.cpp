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
struct Idle {}; struct Dialing { std::string number; int tries = 0; }; struct Talking { std::string number; std::chrono::seconds since{0}; };
using State = std::variant<Idle, Dialing, Talking>; template <class... F> struct overloaded : F... { using F::operator()...; }; template <class... F> overloaded(F...) -> overloaded<F...>;
struct Dial { std::string n; }; struct Answer {}; struct Tick {}; struct Hang {}; using Event = std::variant<Dial, Answer, Tick, Hang>;
State next(const State& s, const Event& e) {
    return std::visit(overloaded{ [](const Idle&, const Dial& d) -> State { return Dialing{d.n}; }, [](const Dialing& x, const Tick&) -> State { if (x.tries >= 2) return Idle{}; return Dialing{x.number, x.tries + 1}; }, [](const Dialing& x, const Answer&) -> State { return Talking{x.number}; }, [](const Talking& t, const Tick&) -> State { return Talking{t.number, t.since + std::chrono::seconds(30)}; }, [](const auto&, const Hang&) -> State { return Idle{}; }, [](const auto& same, const auto&) -> State { return same; } }, s, e);
}
int main() { State s; auto show = [&] { std::visit([](const auto& x) { using T = std::decay_t<decltype(x)>; if constexpr (std::is_same_v<T, Idle>) std::cout << "idle "; else if constexpr (std::is_same_v<T, Dialing>) std::cout << "dialing " << x.number << '/' << x.tries << ' '; else std::cout << "talking " << x.since.count() << "s "; }, s); };
    for (const Event& e : std::vector<Event>{Dial{"42"}, Tick{}, Answer{}, Tick{}, Tick{}, Dial{"7"}, Hang{}, Dial{"9"}, Tick{}, Tick{}, Tick{}}) { s = next(s, e); show(); } std::cout << s.index() << '\n'; }

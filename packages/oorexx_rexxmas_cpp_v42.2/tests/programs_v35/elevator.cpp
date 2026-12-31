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
#include <bitset>
#include <cstddef>
#include <cstdio>
#include <compare>
enum class Dir : signed char { Down = -1, Idle, Up };
constexpr const char* label(Dir d) { constexpr const char* n[] = {"v", "-", "^"}; return n[static_cast<int>(d) + 1]; }
class Lift { int floor_ = 0; Dir dir = Dir::Idle; std::set<int> stops; std::ostream& log; public: explicit Lift(std::ostream& o) : log(o) {} void call(int f) { if (f != floor_) stops.insert(f); } bool step() { if (stops.empty()) { dir = Dir::Idle; return false; } if (dir == Dir::Idle) dir = *stops.begin() > floor_ ? Dir::Up : Dir::Down; if (dir == Dir::Up && stops.upper_bound(floor_) == stops.end()) dir = Dir::Down; else if (dir == Dir::Down && stops.lower_bound(floor_) == stops.begin()) dir = Dir::Up; floor_ += static_cast<int>(dir); log << label(dir) << floor_; if (auto it = stops.find(floor_); it != stops.end()) { stops.erase(it); log << '*'; } log << ' '; return true; } };
int main() { std::ostringstream os; Lift l(os); l.call(3); l.call(1); l.call(-1); int n = 0; while (l.step()) { if (++n == 2) l.call(0); if (n > 40) break; } std::cout << os.str() << n << '\n'; }

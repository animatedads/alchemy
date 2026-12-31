#include <iostream>
#include <array>
#include <string>
#include <bitset>
enum class State : unsigned char { Idle, Run, Stop };
enum Flag { A = 1, B = 1 << 1, C = 1 << 2 };
constexpr const char* name(State s) { switch (s) { case State::Idle: return "idle"; case State::Run: return "run"; case State::Stop: return "stop"; } return "?"; }
State next(State s, char e) { switch (s) { case State::Idle: if (e == 'g') return State::Run; break; case State::Run: if (e == 'p') return State::Idle; if (e == 's') return State::Stop; [[fallthrough]]; case State::Stop: break; default: return State::Idle; } return s; }
struct Ring { std::array<int, 4> d{}; unsigned h = 0, n = 0; void put(int x) { d[(h + n) % d.size()] = x; if (n < d.size()) ++n; else h = (h + 1) % d.size(); } int sum() const { int t = 0; for (unsigned i = 0; i < n; ++i) t += d[(h + i) % d.size()]; return t; } };
int main() {
  State s = State::Idle; for (char e : std::string("xgpgsg")) { s = next(s, e); std::cout << name(s) << ' '; } std::cout << static_cast<int>(s) << '\n';
  unsigned f = A | C; f &= ~A; f ^= B; std::cout << f << ' ' << std::bitset<8>(f) << ' ' << ((f & C) ? "C" : "-") << '\n';
  Ring r; for (int i = 1; i <= 6; ++i) r.put(i * i); std::cout << r.sum() << ' ' << r.d[0] << r.h << '\n';
  int i = 0; do { if (i == 2) continue; std::cout << i; } while (++i < 5); std::cout << '\n';
  for (int a = 0, b = 10; a < b; a += 3, --b) std::cout << a * b << ' '; std::cout << '\n';
}

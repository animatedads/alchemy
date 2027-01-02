// discrete event simulation, state machines, random engines, statistics
#include <algorithm>
#include <array>
#include <chrono>
#include <cmath>
#include <deque>
#include <functional>
#include <iomanip>
#include <iostream>
#include <map>
#include <memory>
#include <numeric>
#include <queue>
#include <random>
#include <ratio>
#include <string>
#include <tuple>
#include <unordered_set>
#include <variant>
#include <vector>
using namespace std::chrono_literals; using Ms = std::chrono::milliseconds;
class Sim { using Action = std::function<void(Sim&)>; struct Ev { Ms at; unsigned seq; Action act; friend bool operator<(const Ev& a, const Ev& b) { return std::tie(b.at, b.seq) < std::tie(a.at, a.seq); } }; std::priority_queue<Ev> q_; Ms now_{}; unsigned seq_ = 0; std::unordered_set<unsigned> dead_; public: unsigned in(Ms d, Action a) { q_.push({now_ + d, seq_, std::move(a)}); return seq_++; } void cancel(unsigned id) { dead_.insert(id); } Ms now() const { return now_; } int run(Ms until) { int n = 0; while (!q_.empty() && q_.top().at <= until) { Ev e = std::move(const_cast<Ev&>(q_.top())); q_.pop(); now_ = e.at; if (dead_.erase(e.seq)) continue; e.act(*this); ++n; } now_ = until; return n; } };
struct Idle {}; struct Busy { int job; Ms start; }; struct Broken { std::string why; }; template <class... F> struct Over : F... { using F::operator()...; }; template <class... F> Over(F...) -> Over<F...>; struct Machine { std::variant<Idle, Busy, Broken> st; std::deque<int> waiting; std::map<int, Ms> took; void arrive(Sim& s, int j) { std::visit(Over{[&](Idle) { begin(s, j); }, [&](auto&) { waiting.push_back(j); }}, st); } void begin(Sim& s, int j) { st = Busy{j, s.now()}; s.in(Ms(10 * j + 5), [this](Sim& t) { finish(t); }); } void finish(Sim& s) { if (auto* b = std::get_if<Busy>(&st)) { took[b->job] = s.now() - b->start; st.emplace<Idle>(); if (!waiting.empty()) { int j = waiting.front(); waiting.pop_front(); begin(s, j); } } } };
template <class T> class Running { T mean_{}, m2_{}; std::size_t n_ = 0; public: void add(T x) { ++n_; T d = x - mean_; mean_ += d / T(n_); m2_ += d * (x - mean_); } T mean() const { return mean_; } T sd() const { return n_ > 1 ? std::sqrt(m2_ / T(n_ - 1)) : T{}; } }; struct Lcg { using result_type = std::uint32_t; std::uint32_t s = 1; static constexpr result_type min() { return 0; } static constexpr result_type max() { return 0xffffffffu; } result_type operator()() { return s = s * 1664525u + 1013904223u; } };
enum class Light { Red, Green, Amber, Count }; constexpr std::array<std::pair<Light, std::chrono::seconds>, 3> plan{{{Light::Green, 30s}, {Light::Amber, 20s}, {Light::Red, 4s}}}; constexpr Light after(Light l, std::chrono::seconds t) { while (t >= plan[static_cast<int>(l)].second) { t -= plan[static_cast<int>(l)].second; l = plan[static_cast<int>(l)].first; } return l; }
int main() {
  Sim s; Machine m; for (int j : {3, 1, 2}) s.in(Ms(j), [&m, j](Sim& x) { m.arrive(x, j); }); auto id = s.in(20ms, [](Sim&) { std::cout << "never"; }); s.in(5ms, [id](Sim& x) { x.cancel(id); }); s.in(50ms, [&](Sim& x) { std::cout << x.now().count() << "ms idx" << m.st.index() << " w" << m.waiting.size() << '\n'; }); std::function<void(Sim&)> tick = [&, n = 0](Sim& x) mutable { if (++n < 4) x.in(25ms, tick); std::cout << 't' << n << '@' << x.now().count() << ' '; }; s.in(0ms, tick); std::cout << s.run(200ms) << '\n'; for (auto [j, t] : m.took) std::cout << j << '=' << t.count() << ' '; std::cout << m.took.size() << std::holds_alternative<Idle>(m.st) << '\n';
  Running<double> r; for (double x : {2., 4., 4., 4., 5., 5., 7., 9.}) r.add(x); std::cout << std::fixed << std::setprecision(4) << r.mean() << ' ' << r.sd() << std::defaultfloat << '\n'; std::mt19937 g(42); std::cout << g() << ' ' << g() << ' '; g.discard(5); std::cout << g() << ' '; std::mt19937_64 g64(7); std::cout << g64() << ' '; std::minstd_rand lc(1); lc(); std::cout << lc() << '\n'; Lcg l; std::array<int, 6> hist{}; std::uniform_int_distribution<int> die(1, 6); for (int i = 0; i < 600; ++i) ++hist[die(l) - 1]; std::cout << std::accumulate(hist.begin(), hist.end(), 0) << (*std::min_element(hist.begin(), hist.end()) > 60); std::vector<int> deck(10); std::iota(deck.begin(), deck.end(), 0); std::shuffle(deck.begin(), deck.end(), l); std::cout << std::is_permutation(deck.begin(), deck.end(), std::array{0, 1, 2, 3, 4, 5, 6, 7, 8, 9}.begin()) << '\n';
  static_assert(after(Light::Red, 31s) == Light::Green); std::cout << int(after(Light::Red, 55s)) << int(after(Light::Green, 300s)) << '\n'; using Frames = std::chrono::duration<double, std::ratio<1, 24>>; Frames f = 2s; auto hm = std::chrono::duration_cast<std::chrono::minutes>(3h + 125s); std::cout << f.count() << ' ' << hm.count() << ' ' << std::chrono::floor<std::chrono::seconds>(-1500ms).count() << std::chrono::round<std::chrono::seconds>(2500ms).count() << std::chrono::ceil<std::chrono::hours>(61min).count() << ' ' << (90s > 1min) << (1h + 30min) / 5min << (100s % 1min).count() << '\n'; }

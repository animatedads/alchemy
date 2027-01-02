// event simulation: bank queue with polymorphic events, strong types, observers
#include <algorithm>
#include <compare>
#include <deque>
#include <iostream>
#include <map>
#include <memory>
#include <numeric>
#include <queue>
#include <random>
#include <set>
#include <string>
#include <vector>
template <class Tag, class T = int> class Strong { T v_{}; public: constexpr Strong() = default; constexpr explicit Strong(T v) : v_(v) {} constexpr T raw() const { return v_; } constexpr auto operator<=>(const Strong&) const = default; Strong& operator++() { ++v_; return *this; } Strong operator++(int) { auto o = *this; ++*this; return o; } friend Strong operator+(Strong a, T b) { return Strong(a.v_ + b); } };
using Time = Strong<struct TimeTag>; using Id = Strong<struct IdTag>;
class World;
struct Event { Time at; int seq = 0; explicit Event(Time t) : at(t) {} virtual ~Event() = default; virtual void fire(World&) = 0; };
struct Later { bool operator()(const std::unique_ptr<Event>& a, const std::unique_ptr<Event>& b) const { return std::tuple(b->at, b->seq) < std::tuple(a->at, a->seq); } };
struct Observer { virtual void arrived(Time, Id) {} virtual void served(Time, Id, int) {} protected: ~Observer() = default; };
class World { std::vector<std::unique_ptr<Event>> q_; int seq_ = 0; std::vector<Observer*> obs_; public: Time now; std::deque<std::pair<Id, Time>> line; int free; explicit World(int n) : free(n) {}
  template <class E, class... A> void at(Time t, A&&... a) { auto e = std::make_unique<E>(t, std::forward<A>(a)...); e->seq = seq_++; q_.push_back(std::move(e)); std::push_heap(q_.begin(), q_.end(), Later{}); }
  void watch(Observer& o) { obs_.push_back(&o); } template <class F> void tell(F f) { for (auto* o : obs_) f(*o); }
  void run() { while (!q_.empty()) { std::pop_heap(q_.begin(), q_.end(), Later{}); auto e = std::move(q_.back()); q_.pop_back(); now = e->at; e->fire(*this); } } };
struct Done : Event { using Event::Event; void fire(World& w) override; };
void serve(World& w, int cost) { if (!w.free || w.line.empty()) return; --w.free; auto [id, since] = w.line.front(); w.line.pop_front(); int wait = w.now.raw() - since.raw(); w.tell([&, i = id](Observer& o) { o.served(w.now, i, wait); }); w.at<Done>(w.now + cost); }
void Done::fire(World& w) { ++w.free; serve(w, 4); }
struct Arrive : Event { Id id; int left; Arrive(Time t, Id i, int n) : Event(t), id(i), left(n) {} void fire(World& w) override { w.line.emplace_back(id, w.now); w.tell([this, &w](Observer& o) { o.arrived(w.now, id); }); serve(w, 7); if (left) w.at<Arrive>(w.now + (id.raw() * 5 % 3 + 1), Id(id.raw() + 1), left - 1); } };
class Log final : public Observer { std::map<int, int> waits_; std::multiset<int> t_; public: void arrived(Time t, Id i) override { std::cout << '+' << i.raw() << '@' << t.raw() << ' '; } void served(Time t, Id i, int w) override { std::cout << '-' << i.raw() << '@' << t.raw() << ' '; ++waits_[w / 5 * 5]; t_.insert(w); } void report() const { std::cout << '\n'; for (auto [b, n] : waits_) std::cout << b << ".." << b + 4 << ": " << std::string(n, '#') << '\n'; std::cout << "median " << *std::next(t_.begin(), t_.size() / 2) << " mean " << std::accumulate(t_.begin(), t_.end(), 0.0) / t_.size() << '\n'; } };
int main() { World w(2); Log l; w.watch(l); w.at<Arrive>(Time(0), Id(1), 9); w.run(); l.report(); std::cout << w.now.raw() << w.free << '\n'; std::mt19937 g(42); std::vector<int> v(8); std::iota(v.begin(), v.end(), 0); std::shuffle(v.begin(), v.end(), g); for (int x : v) std::cout << x; std::cout << ' ' << g() % 1000 << '\n'; }

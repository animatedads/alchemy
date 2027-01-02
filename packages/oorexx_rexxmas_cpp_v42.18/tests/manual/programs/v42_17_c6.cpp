// exceptions, RAII, observers, threads, futures
#include <atomic>
#include <condition_variable>
#include <exception>
#include <functional>
#include <future>
#include <iostream>
#include <list>
#include <memory>
#include <mutex>
#include <optional>
#include <queue>
#include <stdexcept>
#include <string>
#include <system_error>
#include <thread>
#include <vector>
#include <utility>
#include <string_view>
struct Log { std::string s; void operator()(std::string_view t) { s += t; s += ';'; } } lg;
template <class F> class Guard { F f_; bool on_ = true; public: explicit Guard(F f) : f_(std::move(f)) {} Guard(Guard&& o) : f_(std::move(o.f_)), on_(std::exchange(o.on_, false)) {} ~Guard() { if (on_) f_(); } void dismiss() { on_ = false; } };
struct AppError : std::runtime_error { int code; AppError(const std::string& m, int c) : std::runtime_error(m), code(c) {} };
template <class... A> class Signal { struct Slot { int id; std::function<void(A...)> f; }; std::shared_ptr<std::list<Slot>> slots_ = std::make_shared<std::list<Slot>>(); int next_ = 0; public:
  class Connection { std::weak_ptr<std::list<Slot>> w_; int id_; public: Connection(std::weak_ptr<std::list<Slot>> w, int id) : w_(std::move(w)), id_(id) {} void close() { if (auto p = w_.lock()) p->remove_if([this](const Slot& s) { return s.id == id_; }); } bool alive() const { return !w_.expired(); } };
  Connection connect(std::function<void(A...)> f) { slots_->push_back({++next_, std::move(f)}); return {slots_, next_}; } void operator()(A... a) const { for (auto& s : *slots_) s.f(a...); } };
template <class T> class Channel { std::queue<T> q_; mutable std::mutex m_; std::condition_variable cv_; bool closed_ = false; public: void send(T v) { { std::lock_guard l(m_); q_.push(std::move(v)); } cv_.notify_one(); } void close() { { std::scoped_lock l(m_); closed_ = true; } cv_.notify_all(); } std::optional<T> recv() { std::unique_lock l(m_); cv_.wait(l, [this] { return closed_ || !q_.empty(); }); if (q_.empty()) return {}; T v = std::move(q_.front()); q_.pop(); return v; } };
void level3(int x) { Guard g([] { lg("g3"); }); if (x == 1) throw AppError("bad", 42); if (x == 2) throw std::out_of_range("range"); if (x == 3) throw 7; g.dismiss(); }
void level2(int x) try { Guard g([] { lg("g2"); }); level3(x); } catch (const std::out_of_range&) { std::throw_with_nested(std::logic_error("outer")); }
void explain(const std::exception& e, int d = 0) { std::cout << std::string(d, ' ') << e.what() << '\n'; try { std::rethrow_if_nested(e); } catch (const std::exception& n) { explain(n, d + 1); } }
int main() {
  for (int i = 0; i < 4; ++i) try { level2(i); lg("ok"); } catch (const AppError& e) { lg(e.what() + std::to_string(e.code)); } catch (const std::exception& e) { explain(e); } catch (...) { lg("?"); } std::cout << lg.s << '\n';
  Signal<int, const std::string&> sig; int total = 0; auto c1 = sig.connect([&](int n, const std::string&) { total += n; }); auto c2 = sig.connect([&](int n, const std::string& s) { total += n * (int)s.size(); }); sig(2, "abc"); c1.close(); sig(1, "zz"); std::cout << total << c2.alive() << '\n'; { Signal<> tmp; auto c = tmp.connect([] {}); std::optional<Signal<>> o{std::move(tmp)}; o.reset(); std::cout << c.alive() << '\n'; }
  Channel<int> ch; std::atomic<int> sum{0}; { std::vector<std::jthread> ws; for (int i = 0; i < 3; ++i) ws.emplace_back([&] { while (auto v = ch.recv()) sum += *v; }); for (int i = 1; i <= 20; ++i) ch.send(i); ch.close(); } std::cout << sum << '\n';
  auto fut = std::async(std::launch::async, [](int a) -> int { if (a > 2) throw std::invalid_argument("too big"); return a; }, 3); try { fut.get(); } catch (const std::invalid_argument& e) { std::cout << e.what() << '\n'; } std::packaged_task<int(int, int)> t([](int a, int b) { return a * b; }); auto r = t.get_future(); std::thread th(std::move(t), 6, 7); th.join(); std::cout << r.get() << '\n';
  std::exception_ptr p; try { throw std::system_error(std::make_error_code(std::errc::permission_denied)); } catch (...) { p = std::current_exception(); } try { std::rethrow_exception(p); } catch (const std::system_error& e) { std::cout << (e.code() == std::errc::permission_denied) << e.code().value() << '\n'; } std::once_flag f; for (int i = 0; i < 3; ++i) std::call_once(f, [&] { std::cout << "once" << i << '\n'; });
}

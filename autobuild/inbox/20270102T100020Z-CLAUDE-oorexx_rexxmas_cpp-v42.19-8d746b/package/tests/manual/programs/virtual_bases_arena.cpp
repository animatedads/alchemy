// virtual bases, covariant returns, pmr-like arena, custom allocator, unions and bitfields
#include <cassert>
#include <cstddef>
#include <iostream>
#include <list>
#include <memory>
#include <new>
#include <string>
#include <typeinfo>
#include <vector>
struct Dev { std::string id; explicit Dev(std::string i) : id(std::move(i)) { std::cout << "Dev(" << id << ')'; } virtual ~Dev() { std::cout << "~Dev"; } virtual std::string what() const = 0; virtual Dev* clone() const = 0; };
struct In : virtual Dev { In() : Dev("in") { std::cout << "In"; } ~In() override { std::cout << "~In"; } std::string what() const override { return "in"; } virtual int read() { return 1; } };
struct Out : virtual Dev { int sent = 0; Out() : Dev("out") { std::cout << "Out"; } ~Out() override { std::cout << "~Out"; } std::string what() const override { return "out"; } virtual void send(int n) { sent += n; } };
struct Both final : In, Out { Both(std::string n) : Dev(std::move(n)) { std::cout << "Both\n"; } Both(const Both& o) : Dev(o.id + "'"), In(), Out() { sent = o.sent; std::cout << "copy\n"; } ~Both() override { std::cout << "~Both"; } std::string what() const override { return In::what() + "+" + Out::what() + ":" + id; } Both* clone() const override { return new Both(*this); } };
class Arena { alignas(std::max_align_t) std::byte buf_[256]; std::size_t used_ = 0; int live_ = 0; public: void* take(std::size_t n, std::size_t a) { used_ = (used_ + a - 1) / a * a; if (used_ + n > sizeof buf_) throw std::bad_alloc(); void* p = buf_ + used_; used_ += n; ++live_; return p; } void give() noexcept { --live_; } int live() const { return live_; } std::size_t used() const { return used_; } };
struct Flags { unsigned ready : 1, mode : 3, level : 4; };
union Word { unsigned u; unsigned char b[4]; };
int main() {
  { std::unique_ptr<Dev> d = std::make_unique<Both>("x"); dynamic_cast<Out&>(*d).send(5); std::unique_ptr<Dev> c(d->clone()); std::cout << c->what() << dynamic_cast<Both&>(*c).sent << (dynamic_cast<In*>(c.get()) != nullptr) << (typeid(*c) == typeid(Both)) << '\n'; d.reset(); std::cout << '\n'; }
  std::cout << '\n'; Arena a; struct P { double x; int n; ~P() { std::cout << 'p' << n; } }; auto del = [&a](P* p) { p->~P(); a.give(); }; { std::unique_ptr<P, decltype(del)> p(new (a.take(sizeof(P), alignof(P))) P{1.5, 1}, del), q(new (a.take(sizeof(P), alignof(P))) P{2.5, 2}, del); std::cout << p->x + q->x << ' ' << a.live() << ' ' << a.used() << ' '; } std::cout << a.live(); try { a.take(1000, 1); } catch (const std::bad_alloc&) { std::cout << " full\n"; }
  Flags f{1, 5, 9}; f.mode += 4; f.level = 17 & 15; std::cout << f.ready << f.mode << f.level << sizeof f << '\n'; Word w; w.u = 0x01020304; std::cout << int(w.b[0]) << int(w.b[3]) << '\n';
}

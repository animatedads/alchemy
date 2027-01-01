#include <iostream>
#include <memory>
#include <string>
template<class D> struct Counter { static int alive; Counter() { ++alive; } Counter(const Counter&) { ++alive; } ~Counter() { --alive; } }; template<class D> int Counter<D>::alive = 0;
template<class D> struct Eq { friend bool operator!=(const D& a, const D& b) { return !(a == b); } };
struct P : Counter<P>, Eq<P> { int x; explicit P(int v) : x(v) {} bool operator==(const P& o) const { return x == o.x; } }; struct Q : Counter<Q> { std::string s; };
template<class D> struct Clone { std::unique_ptr<D> clone() const { return std::make_unique<D>(static_cast<const D&>(*this)); } }; struct Doc : Clone<Doc> { std::string t = "doc"; int v = 1; };
class Singleton { int n = 0; Singleton() { std::cout << "made\n"; } public: static Singleton& get() { static Singleton s; return s; } int next() { return ++n; } Singleton(const Singleton&) = delete; };
class Builder { std::string s; int n = 0; public: Builder& add(const std::string& t) { if (n++) s += ", "; s += t; return *this; } Builder& times(int k) { std::string c = s; while (--k > 0) s += "|" + c; return *this; } std::string build() && { return std::move(s); } std::string build() const& { return "copy:" + s; } };
int main() { { P a(1), b(2); P c = a; Q q; std::cout << P::alive << Q::alive << (a != b) << (a != c) << '\n'; } std::cout << P::alive << Q::alive << '\n'; Doc d; d.v = 7; auto e = d.clone(); e->t += "!"; std::cout << d.t << e->t << e->v << '\n'; Singleton::get().next(); std::cout << Singleton::get().next() << '\n'; Builder b; b.add("x").add("y").times(2); std::cout << b.build() << ' ' << Builder().add("z").build() << '\n'; }

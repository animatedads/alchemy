#include <iostream>
#include <vector>
#include <cstddef>
#include <new>
#include <string>
template<class T, std::size_t N> class Pool { union Slot { Slot* next; alignas(T) unsigned char raw[sizeof(T)]; }; int used_ = 0; std::vector<T*> live; public: template<class... A> T* make(A&&... a) { if (used_ == static_cast<int>(N)) throw std::bad_alloc(); ++used_; T* p = new T(std::forward<A>(a)...); live.push_back(p); return p; } void free(T* p) { for (auto it = live.begin(); it != live.end(); ++it) if (*it == p) { delete p; live.erase(it); --used_; return; } } int used() const { return used_; } ~Pool() { for (T* p : live) delete p; } };
struct Rec { int id; std::string n; Rec(int i, std::string s) : id(i), n(std::move(s)) {} ~Rec() { std::cout << "-" << id; } };
int main() { Pool<Rec, 2> p; Rec* a = p.make(1, "one"); Rec* b = p.make(2, "two"); std::cout << a->n << b->id << p.used(); try { p.make(3, "x"); } catch (const std::bad_alloc&) { std::cout << " full "; } p.free(a); std::cout << p.used(); p.make(4, "four"); std::cout << '\n'; }

#include <iostream>
#include <vector>
#include <string>
#include <array>
#include <algorithm>
#include <cstdint>
struct Rng { std::uint32_t s; std::uint32_t next() { s = s * 1664525u + 1013904223u; return s >> 16; } int below(int n) { return static_cast<int>(next() % n); } };
struct Card { int rank; char suit; std::string str() const { static const std::array<std::string, 13> r{"A", "2", "3", "4", "5", "6", "7", "8", "9", "T", "J", "Q", "K"}; return r[rank] + suit; } int points() const { return rank == 0 ? 11 : std::min(rank + 1, 10); } };
class Hand { std::vector<Card> c; public: void add(Card x) { c.push_back(x); } int value() const { int v = 0, aces = 0; for (const auto& x : c) { v += x.points(); aces += x.rank == 0; } while (v > 21 && aces-- > 0) v -= 10; return v; } friend std::ostream& operator<<(std::ostream& o, const Hand& h) { for (auto& x : h.c) o << x.str() << ' '; return o << '(' << h.value() << ')'; } };
int main() { std::vector<Card> deck; for (char s : {'S', 'H', 'D', 'C'}) for (int r = 0; r < 13; ++r) deck.push_back({r, s}); Rng g{42}; for (int i = 51; i > 0; --i) std::swap(deck[i], deck[g.below(i + 1)]); for (int round = 0; round < 3; ++round) { Hand p, d; for (int i = 0; i < 2; ++i) { p.add(deck.back()); deck.pop_back(); d.add(deck.back()); deck.pop_back(); } while (p.value() < 17) { p.add(deck.back()); deck.pop_back(); } while (d.value() < 17) { d.add(deck.back()); deck.pop_back(); } const char* r = p.value() > 21 ? "bust" : d.value() > 21 || p.value() > d.value() ? "win" : p.value() == d.value() ? "push" : "lose"; std::cout << p << " vs " << d << ": " << r << '\n'; } std::cout << deck.size() << '\n'; }

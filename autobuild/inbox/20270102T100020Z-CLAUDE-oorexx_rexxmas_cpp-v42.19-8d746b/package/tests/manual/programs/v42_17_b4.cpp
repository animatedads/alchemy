// text table / bank statements, C style mixed with C++: printf, structs, function tables, enum flags, bit tricks
#include <algorithm>
#include <array>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <iostream>
#include <iterator>
#include <numeric>
#include <sstream>
#include <string>
#include <vector>
enum Flag : unsigned { None = 0, Left = 1u << 0, Zero = 1u << 1, Plus = 1u << 2, Hex = 1u << 3 }; constexpr Flag operator|(Flag a, Flag b) { return Flag(unsigned(a) | unsigned(b)); } constexpr Flag& operator|=(Flag& a, Flag b) { return a = a | b; }
struct Spec { Flag f = None; int width = 0; };
static std::string pad(std::string s, const Spec& sp) { if (int n = sp.width - (int)s.size(); n > 0) { if (sp.f & Left) s.append(n, ' '); else if ((sp.f & Zero) && (s[0] == '-' || s[0] == '+')) s.insert(1, n, '0'); else s.insert(0, n, sp.f & Zero ? '0' : ' '); } return s; }
static Spec parse(const char*& p) { Spec s; for (;; ++p) switch (*p) { case '-': s.f |= Left; continue; case '0': s.f |= Zero; continue; case '+': s.f |= Plus; continue; case '#': s.f |= Hex; continue; default: s.width = (int)std::strtol(p, const_cast<char**>(&p), 10); return s; } }
static int gcd(int a, int b) { return b ? gcd(b, a % b) : a; }
typedef int (*BinOp)(int, int); struct Entry { const char* name; BinOp fn; };
static const Entry table[] = {{"gcd", gcd}, {"max", [](int a, int b) { return a > b ? a : b; }}, {"xor", [](int a, int b) { return a ^ b; }}};
struct Node { char key[8]; Node* next; }; static Node* push(Node* h, const char* k) { Node* n = static_cast<Node*>(std::malloc(sizeof *n)); std::strncpy(n->key, k, sizeof n->key - 1); n->key[sizeof n->key - 1] = 0; n->next = h; return n; }
static Node* reverse(Node* h) { Node* r = nullptr; while (h) { Node* t = h->next; h->next = r; r = h; h = t; } return r; }
int cmp(const void* a, const void* b) { return std::strcmp(*(const char* const*)a, *(const char* const*)b); }
unsigned rev8(unsigned char b) { b = (b & 0xF0) >> 4 | (b & 0x0F) << 4; b = (b & 0xCC) >> 2 | (b & 0x33) << 2; return (unsigned char)((b & 0xAA) >> 1 | (b & 0x55) << 1); }
int main(int argc, char**) {
  for (const char* f : {"-8", "08", "+6", "12", "#-10"}) { const char* p = f; Spec s = parse(p); std::string t = std::to_string(s.f & Plus ? 42 : -42); if (s.f & Plus) t = "+" + t; std::printf("[%s]%u,%d%s\n", pad(t, s).c_str(), (unsigned)s.f, s.width, *p ? "!" : ""); }
  for (const Entry& e : table) std::printf("%-4s%5d|%-5d|\n", e.name, e.fn(84, 36), e.fn(7, 7)); Node* h = nullptr; for (auto k : {"alpha", "beta", "gammagamma"}) h = push(h, k); h = reverse(h); while (h) { std::printf("%s>", h->key); Node* d = h; h = h->next; std::free(d); } std::puts("");
  const char* w[] = {"pear", "fig", "apple", "kiwi"}; std::qsort(w, 4, sizeof *w, cmp); for (auto s : w) std::cout << s << ' '; std::cout << std::endl; char buf[32]; int n = std::snprintf(buf, sizeof buf, "%05.1f|%x|%c|%%|%3s", 3.14159, 255, 'z', "ab"); std::cout << n << buf << rev8(0x1D) << '\n';
  std::array<std::array<int, 4>, 3> m{}; int k = 0; for (auto& r : m) std::generate(r.begin(), r.end(), [&k] { return k += 3; }); int tot[4] = {}; for (auto& r : m) std::transform(r.begin(), r.end(), tot, tot, std::plus<>()); std::copy(std::begin(tot), std::end(tot), std::ostream_iterator<int>(std::cout, " ")); char line[] = "a,b;;c"; for (char* t = std::strtok(line, ",;"); t; t = std::strtok(nullptr, ",;")) std::cout << '<' << t << '>'; std::cout << argc << '\n'; std::istringstream in("3 4.5 xyz\nrest of line"); int a; double d; std::string s, r; in >> a >> d >> s; std::getline(in >> std::ws, r); std::cout << a + d << s << r.size() << in.eof() << '\n';
}

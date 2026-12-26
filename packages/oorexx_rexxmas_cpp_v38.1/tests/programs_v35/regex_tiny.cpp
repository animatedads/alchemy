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
bool here(const char* re, const char* s);
bool star(int c, const char* re, const char* s) { do { if (here(re, s)) return true; } while (*s != '\0' && (*s++ == c || c == '.')); return false; }
bool here(const char* re, const char* s) { if (re[0] == '\0') return true; if (re[1] == '*') return star(re[0], re + 2, s); if (re[0] == '$' && re[1] == '\0') return *s == '\0'; if (*s != '\0' && (re[0] == '.' || re[0] == *s)) return here(re + 1, s + 1); return false; }
bool match(const char* re, const char* s) { if (re[0] == '^') return here(re + 1, s); do { if (here(re, s)) return true; } while (*s++ != '\0'); return false; }
int main() { struct Case { const char* re; const char* text; } cases[] = {{"^ab*c$", "abbbc"}, {"b.d", "xxabcde"}, {"^b", "ab"}, {"x*y$", "zzy"}, {"a.*z", "a--z-"}, {"q$", "qa"}}; int n = 0; for (const auto& [re, text] : cases) std::cout << ++n << (match(re, text) ? '+' : '-') << ' '; std::cout << sizeof(cases) / sizeof(cases[0]) << '\n'; }

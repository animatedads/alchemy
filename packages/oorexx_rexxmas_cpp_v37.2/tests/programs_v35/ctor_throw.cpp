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
struct Log { static std::string& s() { static std::string t; return t; } };
struct Part { char c; Part(char k, bool bad = false) : c(k) { if (bad) throw std::runtime_error(std::string("part ") + k); Log::s() += c; } ~Part() { Log::s() += static_cast<char>(std::toupper(c)); } };
struct Base { Part p{'b'}; Base() { Log::s() += '('; } virtual ~Base() { Log::s() += ')'; } };
struct Whole : Base { Part x, y; std::unique_ptr<Part> z; Whole(bool failY, bool failBody) : x('x'), y('y', failY), z(std::make_unique<Part>('z')) { if (failBody) throw std::logic_error("body"); } ~Whole() { Log::s() += '!'; } };
std::string attempt(bool a, bool b) { Log::s().clear(); std::string why = "fine"; try { Whole w(a, b); Log::s() += '.'; } catch (const std::runtime_error& e) { why = e.what(); } catch (const std::exception& e) { why = std::string("other ") + e.what(); } return why + ':' + Log::s(); }
struct Retry { int left; int operator()() { if (left-- > 0) throw left; return 42; } };
template <class F> int with_retry(F&& f, int times) { for (int i = 0;; ++i) try { return f() + i; } catch (int n) { if (i == times) throw std::string("gave up at ") + std::to_string(n); } }
int main() { std::cout << attempt(false, false) << ' ' << attempt(true, false) << ' ' << attempt(false, true) << '\n'; std::cout << with_retry(Retry{2}, 3) << ' '; try { with_retry(Retry{9}, 3); } catch (const std::string& s) { std::cout << s << '\n'; } }

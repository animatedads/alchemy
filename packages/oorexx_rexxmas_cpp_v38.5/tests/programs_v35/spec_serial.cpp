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
template <class T, class = void> struct Serial { static std::string to(const T& t) { std::ostringstream o; o << t; return o.str(); } };
template <> struct Serial<bool> { static std::string to(bool b) { return b ? "yes" : "no"; } };
template <> struct Serial<std::string> { static std::string to(const std::string& s) { return '\'' + s + '\''; } };
template <class A, class B> struct Serial<std::pair<A, B>> { static std::string to(const std::pair<A, B>& p) { return '(' + Serial<A>::to(p.first) + ' ' + Serial<B>::to(p.second) + ')'; } };
template <class T> struct Serial<std::optional<T>> { static std::string to(const std::optional<T>& o) { return o ? Serial<T>::to(*o) : "nil"; } };
template <class T> struct Serial<T, std::void_t<typename T::const_iterator, typename T::value_type>> { static std::string to(const T& c) { std::string s = "["; for (auto it = c.begin(); it != c.end(); ++it) { if (it != c.begin()) s += ' '; s += Serial<std::remove_cv_t<typename T::value_type>>::to(*it); } return s + ']'; } };
template <class T> std::string str(const T& t) { return Serial<T>::to(t); }
int main() { std::cout << str(42) << ' ' << str(true) << ' ' << str(std::string("hi")) << ' ' << str(std::vector<int>{1, 2, 3}) << ' ' << str(std::pair<int, bool>{7, false}) << ' ' << str(std::vector<std::optional<double>>{1.5, std::nullopt}) << ' ' << str(std::set<char>{'b', 'a'}) << ' ' << str(std::vector<std::vector<bool>>{{true}, {}}) << '\n'; }

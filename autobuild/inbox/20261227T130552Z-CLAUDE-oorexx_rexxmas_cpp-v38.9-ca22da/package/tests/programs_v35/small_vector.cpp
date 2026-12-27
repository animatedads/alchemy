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
template <class T, std::size_t N>
class SmallVec {
    T local_[N]{}; std::unique_ptr<T[]> heap_; std::size_t size_ = 0, cap_ = N;
    T* data() { return heap_ ? heap_.get() : local_; }
    const T* data() const { return heap_ ? heap_.get() : local_; }
public:
    using value_type = T; using iterator = T*; using const_iterator = const T*;
    SmallVec() = default;
    SmallVec(std::initializer_list<T> il) { for (const auto& x : il) push_back(x); }
    void push_back(const T& v) { if (size_ == cap_) { auto bigger = std::make_unique<T[]>(cap_ * 2); std::copy(data(), data() + size_, bigger.get()); heap_ = std::move(bigger); cap_ *= 2; } data()[size_++] = v; }
    iterator begin() { return data(); } iterator end() { return data() + size_; }
    const_iterator begin() const { return data(); } const_iterator end() const { return data() + size_; }
    std::size_t size() const noexcept { return size_; } bool spilled() const { return static_cast<bool>(heap_); }
    T& operator[](std::size_t i) { return data()[i]; }
};
template <class C> auto total(const C& c) { typename C::value_type t{}; for (const auto& x : c) t += x; return t; }
int main() { SmallVec<int, 4> v{5, 3, 9}; std::cout << v.spilled(); v.push_back(1); v.push_back(7); std::cout << v.spilled() << ' '; std::sort(v.begin(), v.end()); for (int x : v) std::cout << x; std::cout << ' ' << total(v) << ' '; SmallVec<std::string, 2> s{"b", "a", "c"}; std::sort(s.begin(), s.end(), std::greater<>()); std::cout << total(s) << s.size() << ' ' << *std::max_element(v.begin(), v.end()) << '\n'; }

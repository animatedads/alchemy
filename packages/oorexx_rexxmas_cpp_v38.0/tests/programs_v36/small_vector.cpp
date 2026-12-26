#include <bits/stdc++.h>
template <class T, std::size_t N> class SmallVec { alignas(T) unsigned char buf[N * sizeof(T)]; T* data_ = reinterpret_cast<T*>(buf); std::size_t n = 0, cap = N;
  bool local() const { return data_ == reinterpret_cast<const T*>(buf); }
public: SmallVec() = default; ~SmallVec() { clear(); if (!local()) ::operator delete(data_); } SmallVec(const SmallVec&) = delete; SmallVec& operator=(const SmallVec&) = delete;
  template <class... A> T& emplace_back(A&&... a) { if (n == cap) grow(); return *new (data_ + n++) T(std::forward<A>(a)...); }
  void grow() { std::size_t c = cap * 2; T* p = static_cast<T*>(::operator new(c * sizeof(T))); for (std::size_t i = 0; i < n; ++i) { new (p + i) T(std::move(data_[i])); data_[i].~T(); } if (!local()) ::operator delete(data_); data_ = p; cap = c; }
  void clear() { while (n) data_[--n].~T(); } T* begin() { return data_; } T* end() { return data_ + n; } std::size_t size() const { return n; } bool inlined() const { return local(); } };
int main() { SmallVec<std::string, 2> v; v.emplace_back("one"); v.emplace_back(3, 'x'); std::cout << v.inlined(); v.emplace_back("three"); std::cout << v.inlined() << v.size(); for (auto& s : v) std::cout << ' ' << s; std::cout << '\n'; }

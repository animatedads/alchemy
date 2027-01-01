#include <iostream>
#include <vector>
#include <utility>
#include <functional>
#include <algorithm>
#include <random>
template <class It, class Cmp = std::less<>> void insertion(It b, It e, Cmp c = {}) { for (It i = b; i != e; ++i) for (It j = i; j != b && c(*j, *(j - 1)); --j) std::iter_swap(j, j - 1); }
template <class T> void quick(std::vector<T>& v, int lo, int hi) { if (lo >= hi) return; T p = v[(lo + hi) / 2]; int i = lo, j = hi; while (i <= j) { while (v[i] < p) ++i; while (p < v[j]) --j; if (i <= j) std::swap(v[i++], v[j--]); } quick(v, lo, j); quick(v, i, hi); }
template <class T> std::vector<T> mergeSort(std::vector<T> v) { if (v.size() < 2) return v; auto mid = v.begin() + v.size() / 2; std::vector<T> l(v.begin(), mid), r(mid, v.end()); l = mergeSort(std::move(l)); r = mergeSort(std::move(r)); std::vector<T> o; o.reserve(v.size()); auto a = l.begin(), b = r.begin(); while (a != l.end() && b != r.end()) o.push_back(*b < *a ? *b++ : *a++); o.insert(o.end(), a, l.end()); o.insert(o.end(), b, r.end()); return o; }
void heapify(std::vector<int>& a, int n, int i) { int m = i, l = 2 * i + 1, r = l + 1; if (l < n && a[l] > a[m]) m = l; if (r < n && a[r] > a[m]) m = r; if (m != i) { std::swap(a[i], a[m]); heapify(a, n, m); } }
void heapSort(std::vector<int>& a) { int n = a.size(); for (int i = n / 2 - 1; i >= 0; --i) heapify(a, n, i); for (int i = n - 1; i > 0; --i) { std::swap(a[0], a[i]); heapify(a, i, 0); } }
template <class C> void show(const char* n, const C& c) { std::cout << n << ':'; for (auto& x : c) std::cout << ' ' << x; std::cout << '\n'; }
int main() { const std::vector<int> src{9, 4, 7, 1, 8, 2, 2, 6}; auto a = src; insertion(a.begin(), a.end()); show("ins", a); a = src; insertion(a.begin(), a.end(), std::greater<int>{}); show("desc", a); a = src; quick(a, 0, a.size() - 1); show("quick", a); show("merge", mergeSort(src)); a = src; heapSort(a); show("heap", a); std::vector<std::string> w{"pear", "fig", "apple"}; quick(w, 0, 2); show("str", w); int raw[] = {3, 1, 2}; insertion(raw, raw + 3); show("raw", raw); }

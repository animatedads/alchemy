#include <iostream>
#include <initializer_list>
#include <iterator>
template<class T> class List {
  struct Node { T v; Node* next; }; Node* head = nullptr; std::size_t n = 0;
public:
  class iterator { Node* p; public: using iterator_category = std::forward_iterator_tag; using value_type = T; using difference_type = std::ptrdiff_t; using pointer = T*; using reference = T&;
    explicit iterator(Node* q = nullptr) : p(q) {} T& operator*() const { return p->v; } T* operator->() const { return &p->v; }
    iterator& operator++() { p = p->next; return *this; } iterator operator++(int) { iterator t = *this; ++*this; return t; }
    bool operator==(const iterator& o) const { return p == o.p; } bool operator!=(const iterator& o) const { return p != o.p; } };
  List() = default; List(std::initializer_list<T> l) { for (auto it = std::rbegin(l); it != std::rend(l); ++it) push(*it); }
  List(const List& o) { Node** t = &head; for (Node* q = o.head; q; q = q->next) { *t = new Node{q->v, nullptr}; t = &(*t)->next; ++n; } }
  ~List() { while (head) { Node* d = head; head = head->next; delete d; } }
  void push(T v) { head = new Node{std::move(v), head}; ++n; }
  void reverse() { Node* prev = nullptr; while (head) { Node* nx = head->next; head->next = prev; prev = head; head = nx; } head = prev; }
  iterator begin() const { return iterator(head); } iterator end() const { return iterator(); } std::size_t size() const { return n; }
};
int main() {
  List<int> a{1, 2, 3, 4}; List<int> b = a; b.reverse(); b.push(9);
  for (int x : a) std::cout << x << ' '; std::cout << '\n';
  for (auto it = b.begin(); it != b.end(); it++) { *it *= 2; std::cout << *it << ' '; } std::cout << b.size() << '\n';
  int s = 0; for (const auto& x : b) s += x; std::cout << s << '\n';
}

#include <iostream>
#include <string>
#include <vector>
struct Node { int v; Node *l = nullptr, *r = nullptr; explicit Node(int x) : v(x) {} ~Node() { delete l; delete r; } };
Node* insert(Node* t, int v) { if (!t) return new Node(v); (v < t->v ? t->l : t->r) = insert(v < t->v ? t->l : t->r, v); return t; }
void inorder(const Node* t, std::vector<int>& o) { if (t) { inorder(t->l, o); o.push_back(t->v); inorder(t->r, o); } }
Node* erase(Node* t, int v) { if (!t) return t; if (v < t->v) t->l = erase(t->l, v); else if (v > t->v) t->r = erase(t->r, v); else { if (!t->l || !t->r) { Node* c = t->l ? t->l : t->r; t->l = t->r = nullptr; delete t; return c; } Node* m = t->r; while (m->l) m = m->l; t->v = m->v; t->r = erase(t->r, m->v); } return t; }
int depth(const Node* t) { return t ? 1 + std::max(depth(t->l), depth(t->r)) : 0; }
int** grid(int n) { int** g = new int*[n]; for (int i = 0; i < n; ++i) { g[i] = new int[n]; for (int j = 0; j < n; ++j) g[i][j] = i ^ j; } return g; }
int main() { Node* t = nullptr; for (int x : {50, 30, 70, 20, 40, 60, 80, 35}) t = insert(t, x); t = erase(t, 30); t = erase(t, 50); std::vector<int> o; inorder(t, o); for (int x : o) std::cout << x << ' '; std::cout << depth(t) << t->v << '\n'; delete t; int** g = grid(4); int s = 0; for (int i = 0; i < 4; ++i) { for (int j = 0; j < 4; ++j) s += g[i][j]; delete[] g[i]; } delete[] g; std::cout << s << '\n'; int a = 1, b = 2; int *pa = &a, *pb = &b; std::swap(pa, pb); *pa += 10; std::cout << a << b << *pa << '\n'; }

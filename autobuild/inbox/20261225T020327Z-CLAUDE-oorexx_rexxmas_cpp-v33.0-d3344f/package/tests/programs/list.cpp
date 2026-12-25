#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <sstream>
#include <iomanip>
#include <stdexcept>
#include <queue>
#include <stack>
#include <functional>
#include <numeric>
#include <optional>
#include <cmath>
struct Node { int v; Node* next; Node(int x) : v(x), next(nullptr) {} };
class List { Node* head = nullptr; int n = 0; public: void push(int x) { Node* k = new Node(x); k->next = head; head = k; n++; } void reverse() { Node* p = nullptr; while (head) { Node* t = head->next; head->next = p; p = head; head = t; } head = p; } void print() const { for (Node* k = head; k; k = k->next) std::cout << k->v << (k->next ? "," : "\n"); } int size() const { return n; } ~List() { while (head) { Node* t = head->next; delete head; head = t; } } };
int main() { List l; for (int i = 1; i <= 5; i++) l.push(i * i); l.print(); l.reverse(); l.print(); std::cout << l.size() << "\n"; return 0; }

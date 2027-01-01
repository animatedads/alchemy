 struct Node { int v; Node* next; };
int main(){ Node* head = nullptr; for (int i = 0; i < 3; ++i) head = new Node{i, head}; int s = 0; for (Node* p = head; p; p = p->next) s = s * 10 + p->v; while (head) { Node* n = head->next; delete head; head = n; } std::cout << s << '\n'; int* a = new int[4](); a[2] = 7; std::cout << a[0] << a[2] << '\n'; delete[] a; return 0; }

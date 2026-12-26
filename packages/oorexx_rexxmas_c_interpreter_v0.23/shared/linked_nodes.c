struct Node { int v; struct Node *next; }; int main() { struct Node a; struct Node b; a.next=&b; b.v=8; return a.next->v; }

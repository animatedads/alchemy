 typedef struct node{int v; struct node* next;} node;
int main(){ node* a=0; node n; n.v=3; n.next=&n; std::cout<<n.next->v; return 0; }

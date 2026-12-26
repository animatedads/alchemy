struct B{ int v; int n; }; int main(){ B* b=new B{4,1}; std::cout<<b->v<<b->n; delete b; int* q=new int{7}; std::cout<<*q; delete q; return 0; }

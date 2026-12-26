 struct P{ int n; int m; };
int main(){ P* p=new P(); std::cout<<p->n; delete p; auto q=std::make_unique<P>(); std::cout<<q->m; auto r=std::make_shared<P>(); std::cout<<r->m; P* a=new P[2](); std::cout<<a[1].m; delete[] a; P* z=new P{}; std::cout<<z->m; delete z; return 0; }

 struct A{ int x; A(int v):x(v){ std::cout<<'+'; } ~A(){ std::cout<<'-'; } };
int main(){ A* p=static_cast<A*>(::operator new(2*sizeof(A))); for(int i=0;i<2;++i) new(p+i) A(i); for(int i=0;i<2;++i) std::cout<<p[i].x; for(int i=0;i<2;++i) p[i].~A(); ::operator delete(p); return 0; }

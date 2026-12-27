 struct A{ int x; A(int v):x(v){ std::cout<<'+'; } ~A(){ std::cout<<'-'; } };
int main(){ std::allocator<A> al; A* p=al.allocate(2); std::construct_at(p,1); std::construct_at(p+1,2); std::cout<<p[1].x; std::destroy(p,p+2); al.deallocate(p,2); return 0; }

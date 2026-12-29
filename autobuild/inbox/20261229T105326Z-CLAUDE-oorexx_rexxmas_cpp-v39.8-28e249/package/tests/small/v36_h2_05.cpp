 struct A{ int x; A(int v):x(v){ std::cout<<'+'; } ~A(){ std::cout<<'-'; } };
int main(){ alignas(A) unsigned char b[sizeof(A)]; A* a=new(b) A(5); std::cout<<a->x; a->~A(); return 0; }

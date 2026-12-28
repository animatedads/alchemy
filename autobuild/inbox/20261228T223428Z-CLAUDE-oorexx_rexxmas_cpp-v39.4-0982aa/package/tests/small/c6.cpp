struct T{ int h=0,c=3; int *p=nullptr,q[2]; int z{2}, y; }; int main(){ T t; t.q[1]=4; std::cout<<t.h<<t.c<<(t.p==nullptr)<<t.q[1]<<t.z; return 0; }

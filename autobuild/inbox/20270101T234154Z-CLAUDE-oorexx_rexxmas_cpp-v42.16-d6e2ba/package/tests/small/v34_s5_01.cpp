struct C{ int x; int add(int k) const { return x+k; } };
int main(){ int C::*f=&C::x; int (C::*g)(int) const=&C::add; C c{3}; C* p=&c; c.*f=5; std::cout<<c.*f<<(c.*g)(2)<<(p->*g)(1)<<p->*f; auto h=&C::add; std::cout<<std::invoke(h,c,10)<<std::invoke(&C::x,p); return 0; }

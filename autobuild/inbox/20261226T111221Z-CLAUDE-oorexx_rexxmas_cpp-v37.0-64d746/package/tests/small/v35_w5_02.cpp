 struct A{ struct I{ int x=1; }; }; template<class T> int sz(){ typename T::I i; return i.x; }
int main(){ std::cout<<sz<A>(); return 0; }

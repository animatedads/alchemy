struct B{ virtual ~B(){} }; struct D:B{ int k=4; }; struct E:B{};
int main(){ B* b=new D; try{ D& d=dynamic_cast<D&>(*b); std::cout<<d.k; E& e=dynamic_cast<E&>(*b); std::cout<<"no"; }catch(const std::bad_cast&){ std::cout<<"bc"; } std::cout<<(dynamic_cast<E*>(b)==nullptr); delete b; return 0; }

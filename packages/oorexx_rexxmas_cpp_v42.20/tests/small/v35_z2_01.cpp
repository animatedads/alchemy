 template<class E> struct Ex{ const E& self() const { return static_cast<const E&>(*this); } }; struct V: Ex<V>{ int x=0; }; template<class E> void show(const Ex<E>& e){ std::cout<<e.self().x; E c=e.self(); std::cout<<c.x; }
int main(){ V a; a.x=3; show(a); return 0; }

 struct N{ double v; }; struct B{ int z; }; using E=std::variant<N,std::shared_ptr<B>>; template<class... T> struct O:T...{ using T::operator()...; }; template<class... T> O(T...)->O<T...>;
int main(){ E e=std::make_shared<B>(B{2}); std::visit(O{[&](const N& n){ std::cout<<n.v; },[&](const std::shared_ptr<B>& b){ std::cout<<b->z; }},e); return 0; }

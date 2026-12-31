 struct N{ double v; }; struct B{ int z; }; using E=std::variant<N,std::shared_ptr<B>>;
int main(){ E e=std::make_shared<B>(B{2}); std::visit([&](auto&& b){ using T=std::decay_t<decltype(b)>; if constexpr(std::is_same_v<T,N>) std::cout<<'n'; else std::cout<<b->z; },e); return 0; }

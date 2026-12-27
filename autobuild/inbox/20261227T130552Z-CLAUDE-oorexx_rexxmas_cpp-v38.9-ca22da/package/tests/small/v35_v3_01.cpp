 struct N{ double v; }; struct V{ std::string n; }; using E=std::variant<N,V>; template<class... T> struct O:T...{ using T::operator()...; }; template<class... T> O(T...)->O<T...>; std::ostream& operator<<(std::ostream& os,const E& e){ std::visit(O{[&](const N& n){ os<<n.v; },[&](const V& v){ os<<v.n; }},e); return os; }
int main(){ E e=N{1}; std::cout<<e; e=V{"q"}; std::cout<<e; return 0; }

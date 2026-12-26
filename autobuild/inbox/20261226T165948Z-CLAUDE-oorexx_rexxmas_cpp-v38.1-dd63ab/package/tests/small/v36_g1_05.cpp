 struct A{ std::unique_ptr<int> p; template<class T,class=std::enable_if_t<!std::is_same_v<std::decay_t<T>,A>>> A(T&& x):p(new int(x)){} A(const A& o):p(new int(*o.p+10)){} A(A&&) noexcept = default; };
int main(){ std::vector<A> v; v.push_back(A(1)); v.push_back(A(2)); v.emplace_back(3); std::cout<<*v[0].p<<*v[2].p; return 0; }

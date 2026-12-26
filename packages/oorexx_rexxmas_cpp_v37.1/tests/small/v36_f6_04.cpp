 struct A { std::string t; template<class T, class=std::enable_if_t<!std::is_same_v<std::decay_t<T>,A>>> A(T&& x):t(std::forward<T>(x)){} A(const A& o):t(o.t+"1"){} };
int main(){ A a=std::string("x"); A b=a; std::cout<<a.t<<b.t; const A c=a; A d(c); A e(std::move(a)); std::cout<<d.t<<e.t; return 0; }

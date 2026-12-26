 struct A { std::string t; template<class T, class=std::enable_if_t<!std::is_same_v<std::decay_t<T>,A>>> A(T&& x):t(x){} A(const A& o):t(o.t+"1"){} };
int main(){ A a=std::string("x"); std::cout<<a.t; A b(a); std::cout<<b.t; return 0; }

 template <class X> struct T { X x; X twice() const { return x + x; } template <class U> U get() const { return static_cast<U>(x); } };
int main(){ std::vector<T<int>> v{{4}}; auto it = v.begin(); std::cout << it->twice() << it->get<long>() << '\n'; return 0; }

 struct C{ template<class T> T get(T f) const { if constexpr(std::is_same_v<T,double>) return f*3; else if constexpr(std::is_same_v<T,bool>) return !f; return f; } };
int main(){ C c; std::cout<<c.get(1L)<<c.get(0.5)<<c.get(true); return 0; }

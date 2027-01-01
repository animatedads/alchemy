 struct P{int x=4;}; template<class T> auto g(T t) requires requires{ t.x; } { return t.x; } template<class T> auto g(T t) requires std::integral<T> { return 9; }
int main(){ std::cout<<g(1)<<g(P{}); return 0; }

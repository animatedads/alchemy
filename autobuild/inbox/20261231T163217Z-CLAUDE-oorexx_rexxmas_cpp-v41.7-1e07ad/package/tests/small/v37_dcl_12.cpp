 inline int x = 3; struct S{ static inline int k = 4; static constexpr double pi = 3.5; }; inline int f(){ return 5; } constexpr int g(int n){ return n * 3; } inline constexpr int h = g(1); template<class T> inline constexpr std::size_t v = sizeof(T);
int main(){ std::cout<<x<<S::k<<f()<<g(2)<<h<<v<int><<v<char>; return 0; }

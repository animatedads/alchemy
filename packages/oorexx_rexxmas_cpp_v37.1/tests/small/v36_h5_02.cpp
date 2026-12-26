 class F{ static constexpr int B=10; static inline int n=1; int v; public: F(int x):v(x){} friend int operator+(F a,F b){ ++n; return (a.v+b.v)*B+n; } friend int g(F x){ return B+x.v+n; } };
int main(){ F a{2}; std::cout<<a+a<<g(a); return 0; }

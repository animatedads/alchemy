 class Out { static int g(){ return 5; } public: struct B { int f(){ return g()+k; } }; static constexpr int k=3; enum E{X=4}; struct C { int h(){ return X; } }; };
int main(){ Out::B b; std::cout<<b.f(); return 0; }

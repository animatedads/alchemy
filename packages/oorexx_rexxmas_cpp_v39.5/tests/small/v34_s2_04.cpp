template<int N> struct S{ static constexpr int v=N*2; static int twice(){ return v*2; } };
int main(){ std::cout<<S<3>::v<<S<5>::v<<S<3>::twice(); return 0; }

 extern const int ec = 5; static int f(){ return 6; } namespace { int hidden = 7; }
int main(){ static int s = 1; const int c = 2; constexpr int e = 3; static const int sc = 4; extern const int ec; std::cout<<s<<c<<e<<sc<<ec<<f(); return 0; }

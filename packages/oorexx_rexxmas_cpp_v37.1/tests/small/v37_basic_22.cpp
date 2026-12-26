 int f(int){ return 1; } int f(double){ return 2; } int f(char){ return 3; } int f(const char*){ return 4; } int f(std::nullptr_t){ return 5; } int f(bool){ return 6; } int f(long){ return 7; } int f(unsigned){ return 8; } int f(float){ return 9; }
int main(){ std::cout<<f(1)<<f(1.0)<<f('a')<<f("s")<<f(nullptr)<<f(true)<<f(1L)<<f(1u)<<f(1.0f); return 0; }

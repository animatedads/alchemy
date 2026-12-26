 const char* f(int){return "i";} const char* f(long){return "l";} const char* f(long long){return "L";} const char* f(unsigned){return "u";} const char* f(unsigned long){return "ul";} const char* f(unsigned long long){return "UL";}
int main(){ std::cout<<f(1)<<f(1L)<<f(1LL)<<f(1U)<<f(1UL)<<f(1ULL)<<f('a')<<f((short)1); return 0; }

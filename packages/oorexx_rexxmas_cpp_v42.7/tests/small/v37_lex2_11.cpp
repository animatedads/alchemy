 int operator""_raw(const char* s){ return std::strlen(s); }
int main(){ std::cout<<123_raw<<0x1F_raw<<1.5_raw; return 0; }

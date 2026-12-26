 struct IP{ union{ std::uint32_t v; std::uint8_t b[4]; }; };
int main(){ IP a; a.v=0x0a000001; std::cout<<(int)a.b[3]<<"."<<(int)a.b[0]; a.b[0]=7; std::cout<<std::hex<<a.v; return 0; }

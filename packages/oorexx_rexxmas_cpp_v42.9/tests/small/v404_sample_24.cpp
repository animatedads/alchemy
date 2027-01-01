 #include <bitset>
int main(){ std::bitset<8> b("10110"); b.flip(0); b <<= 1; std::cout << b << b.count() << b.test(2) << b.to_ulong() << (b & std::bitset<8>(0x0f)) << '\n'; return 0; }

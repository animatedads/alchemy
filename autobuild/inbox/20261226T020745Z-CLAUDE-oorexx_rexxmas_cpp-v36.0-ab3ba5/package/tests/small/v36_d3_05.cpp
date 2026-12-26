int main(){ std::bitset<4> a("0110"),b(5); std::cout<<(a^b)<<(a|b).count()<<(~b).to_ulong()<<(a<<1)<<(a>>1)<<(a&b); a^=b; std::cout<<a; b|=a; b<<=1; std::cout<<b<<(a==b)<<(a!=b); return 0; }

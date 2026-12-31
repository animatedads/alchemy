 
int main(){ unsigned char c=250; c+=10; std::cout<<int(c); short s=32767; s++; std::cout<<s; int i=-7; std::cout<<i/2<<i%3<<(i>>1)<<(unsigned)i%10; long long l=1LL<<40; std::cout<<l; unsigned u=0; --u; std::cout<<u; std::cout<<(1.0f/3==1.0/3)<<(0.1+0.2==0.3)<<std::numeric_limits<int>::max(); char d='a'+1; std::cout<<d<<'a'+1; return 0; }

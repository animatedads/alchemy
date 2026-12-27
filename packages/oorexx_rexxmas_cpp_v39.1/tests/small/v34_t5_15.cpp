int main(){ float f=0.1f; std::uint32_t i; std::memcpy(&i,&f,4); i=0x5f3759df-(i>>1); std::memcpy(&f,&i,4); std::cout<<f; return 0; }

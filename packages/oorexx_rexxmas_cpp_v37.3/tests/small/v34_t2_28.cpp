int main(){ union U{double d; unsigned long long u;}; U x; x.d=1.0; std::cout<<x.u; x.u=0x4000000000000000ull; std::cout<<" "<<x.d; return 0; }

int main(){ double d=0.1; std::cout<<std::hex<<std::bit_cast<unsigned long long>(d)<<" "<<std::bit_cast<unsigned>(0.1f)<<" "<<std::bit_cast<long long>(-2.5); return 0; }

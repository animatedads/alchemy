 
int main(){ int i = 0x41424344; char* p = reinterpret_cast<char*>(&i); std::cout<<p[0]<<p[3]; float f = 1.0f; std::uint32_t u; std::memcpy(&u, &f, 4); std::cout<<std::hex<<u<<std::dec; std::uintptr_t a = reinterpret_cast<std::uintptr_t>(&i); std::cout<<(reinterpret_cast<int*>(a) == &i)<<*reinterpret_cast<unsigned char*>(&i) + 0; return 0; }

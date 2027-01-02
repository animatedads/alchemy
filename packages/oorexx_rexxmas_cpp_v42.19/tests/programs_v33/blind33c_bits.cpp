#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <cstdint>
uint32_t rotl(uint32_t x,int r){ return (x<<r)|(x>>(32-r)); }
uint16_t crc(const std::string& s){ uint16_t c=0xFFFF; for(unsigned char ch:s){ c^=ch<<8; for(int i=0;i<8;i++) c=(c&0x8000)?(c<<1)^0x1021:c<<1; } return c; }
int main(){ std::cout<<std::hex<<rotl(0x80000001u,4)<<" "<<crc("123456789")<<std::dec<<" "; uint8_t u=250; u+=10; int8_t s=(int8_t)200; std::cout<<(int)u<<" "<<(int)s<<" "<<(~0u>>28)<<" "<<(-17>>2)<<" "<<(-17/4)<<(-17%4)<<" "; uint64_t f=1; for(int i=1;i<=20;i++) f*=i; std::cout<<f<<" "<<(f&0xFFFF)<<" "<<(5^3|8&12)<<"\n"; }

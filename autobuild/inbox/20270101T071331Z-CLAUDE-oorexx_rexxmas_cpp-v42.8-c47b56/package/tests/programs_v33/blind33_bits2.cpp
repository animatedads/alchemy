#include <iostream>
#include <cstdint>
uint32_t rotl(uint32_t x,int k){ return (x<<k)|(x>>(32-k)); }
uint32_t hash(const char* s){ uint32_t h=2166136261u; while(*s){ h^=(unsigned char)*s++; h*=16777619u; } return h; }
int pop(uint64_t x){ int c=0; for(;x;x&=x-1) c++; return c; }
int main(){ std::cout<<hash("hello")<<" "<<rotl(0x80000001u,4)<<" "<<pop(0xFF00FF00FFull)<<" "<<(int8_t)200+0<<" "<<(uint16_t)70000<<" "<<(-7>>1)<<" "<<(-7/2)<<(-7%3)<<"\n"; return 0; }

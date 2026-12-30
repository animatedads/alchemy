// Commissioning-only adapter: dev37 binary frame in ABI2 directional banks.
// Architecture Tom Dyer. Implementation ChatGPT. Not production ABI2 envelope.
// dev39 (Claude (Opus 5.6), grid chat): 14 MiB each way, all of the bank behind its 2 MiB of headers; umi_wire_take gives
// the runner the bytes where they lie; copies go eight bytes at a time.  The addresses and the headers are unchanged.
#include <stdint.h>
#include <stddef.h>
extern "C" int eh_host_main();
namespace {
constexpr uintptr_t DOWN=0x100000000ULL, UP=0x101000000ULL;
constexpr size_t H=0x1000,E=0x2000,A=0x5000,B=0x200000,C=14*1024*1024;
volatile uint8_t* const d=reinterpret_cast<volatile uint8_t*>(DOWN);
volatile uint8_t* const u=reinterpret_cast<volatile uint8_t*>(UP);
size_t inlen=0,ipos=0,opos=0;
uint64_t gen=0,inv=0;
uint64_t get(const volatile uint8_t* p,size_t n){uint64_t v=0;for(size_t i=0;i<n;i++)v|=uint64_t(p[i])<<(8*i);return v;}
void put(volatile uint8_t* p,uint64_t v,size_t n){for(size_t i=0;i<n;i++)p[i]=uint8_t(v>>(8*i));}
bool eq(const volatile uint8_t* p,const char* s,size_t n){for(size_t i=0;i<n;i++)if(p[i]!=uint8_t(s[i]))return false;return true;}
void str(volatile uint8_t* p,const char* s,size_t n){for(size_t i=0;i<n;i++)p[i]=uint8_t(s[i]);}
bool zero(const volatile uint8_t* p,size_t n){for(size_t i=0;i<n;i++)if(p[i])return false;return true;}
uint64_t acquire(const volatile uint8_t* p){return __atomic_load_n(reinterpret_cast<const volatile uint64_t*>(p),__ATOMIC_ACQUIRE);}
void publish(volatile uint8_t* p,uint64_t v){__atomic_store_n(reinterpret_cast<volatile uint64_t*>(p),v,__ATOMIC_RELEASE);}
void copy(uint8_t* t,const uint8_t* f,size_t n){size_t w=n/8;n&=7;asm volatile("rep movsq":"+D"(t),"+S"(f),"+c"(w)::"memory");asm volatile("rep movsb":"+D"(t),"+S"(f),"+c"(n)::"memory");}
[[noreturn]] void finish(uint32_t v){asm volatile("outl %0,%1"::"a"(v),"Nd"(uint16_t(0xf4)):"memory");for(;;)asm volatile("cli; hlt");}
}
// The frame stays as the parent wrote it until the guest has ended: the parent writes DOWN's bulk once, before the sequence word.
extern "C" const unsigned char* umi_wire_take(size_t n){
    if(n>inlen-ipos)return nullptr;
    auto* p=reinterpret_cast<const unsigned char*>(DOWN+B+ipos);ipos+=n;return p;
}
extern "C" long umi_wire_io(long nr,long fd,void* ptr,size_t n){
    auto p=static_cast<uint8_t*>(ptr);
    if(nr==0&&fd==0){if(n>inlen-ipos)return -5;copy(p,reinterpret_cast<const uint8_t*>(DOWN+B+ipos),n);ipos+=n;return long(n);}
    if(nr==1&&fd==1){if(n>C-opos)return -5;copy(reinterpret_cast<uint8_t*>(UP+B+opos),p,n);opos+=n;return long(n);}
    return -5;
}
extern "C" void kernel_main(uint32_t magic,uint32_t){
    if(magic!=0x2badb002u||!eq(d,"UMIBNK01",8))finish(0x11);
    gen=get(d+8,8);
    // Offset 24 flag and +0x5000 ack are commissioning-only. Flag zero
    // preserves the original single-run transport for the emulator backend.
    const uint64_t hold=get(d+24,8);
    if(!gen||get(d+16,8)!=16*1024*1024||hold>1||!zero(d+32,32)||!zero(d+A,8))finish(0x11);
    str(u,"UMIBRD01",8);put(u+8,gen,8);publish(u+16,1);
    while(!(inv=acquire(d+H)))asm volatile("pause");
    if(get(d+H+8,8)!=gen||get(d+H+16,8)!=inv||get(d+H+24,4)!=16||!zero(d+H+28,36)
       ||!eq(d+E,"UMIWIRE1",8)||!zero(d+E+12,4))finish(0x11);
    inlen=get(d+E+8,4);
    if(inlen<49||inlen>C||!eq(d+B,"UMIIN001",8)||get(d+B+8,8)!=gen||get(d+B+16,8)!=inv)finish(0x11);
    int rc=eh_host_main();
    if(rc||ipos!=inlen||opos<64)finish(rc>=20&&rc<=24?uint32_t(rc):0x11);
    str(u+E,"UMIWIRE1",8);put(u+E+8,opos,4);
    put(u+H+8,gen,8);put(u+H+16,inv,8);put(u+H+24,16,4);
    publish(u+H,inv);
    // Completion is only a hint to the parent. The final reply must be
    // collected after the exact QEMU writer exits. No data changes in hold.
    if(hold){
        uint64_t ack;
        while(!(ack=acquire(d+A)))asm volatile("pause");
        if(ack!=inv)finish(0x11);
    }
    finish(0x10);
}

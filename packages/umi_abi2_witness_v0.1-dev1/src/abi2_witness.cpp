// abi2_witness.cpp -- µMI mailbox ABI 2 (DOWN/UP banks) QEMU witness, guest side.  Architecture: Tom Dyer.
// ABI 2 layout: ChatGPT (REQ-00011611).  Witness: Claude (Opus 5.5), grid chat, 13 Dec 2026, from ChatGPT's
// template_witness.cpp.  Not the µMI guest.  DOWN at 4 GiB (pc-dimm, ROM to this guest), UP at 4 GiB + 16 MiB.
// Bank offsets (both banks): 0 boot descriptor / readiness, 0x1000 run header, 0x2000 run envelope,
// 0x3000 service header, 0x4000 service payload.  Header: u64 seq@0, gen@8, inv@16, u32 len@24.
#include <stdint.h>
#include <stddef.h>
static inline void out(uint16_t p,uint8_t v){asm volatile("outb %0,%1"::"a"(v),"Nd"(p));}
static inline uint8_t in(uint16_t p){uint8_t v;asm volatile("inb %1,%0":"=a"(v):"Nd"(p));return v;}
static void serial_init(){out(0x3f9,0);out(0x3fb,0x80);out(0x3f8,1);out(0x3f9,0);out(0x3fb,3);out(0x3fa,0xc7);out(0x3fc,0x0b);}
static void say(const char *s){while(*s){while(!(in(0x3fd)&0x20)){}out(0x3f8,*s++);}}
static void hex(uint64_t v){char b[19];b[0]='0';b[1]='x';for(int i=0;i<16;i++){int d=(v>>(60-4*i))&15;b[2+i]=d<10?'0'+d:'a'+d-10;}b[18]=0;say(b);}
static inline void barrier(){asm volatile("":::"memory");}
typedef volatile uint8_t vb; typedef volatile uint64_t vq; typedef volatile uint32_t vd;
static vb *const DOWN=reinterpret_cast<vb*>(0x100000000UL);
static vb *const UP=reinterpret_cast<vb*>(0x101000000UL);
static uint32_t crc(vb *p,size_t n){uint32_t x=~0u;for(size_t i=0;i<n;i++){x^=p[i];for(int b=0;b<8;b++)x=(x>>1)^((0u-(x&1u))&0xedb88320u);}return ~x;}
static bool starts(vb *p,const char *s){for(size_t i=0;s[i];i++)if(p[i]!=(uint8_t)s[i])return false;return true;}
static void put(vb *p,const char *s){size_t i=0;for(;s[i];i++)p[i]=s[i];p[i]=0;}
static bool waitSeq(vb *bank,size_t off,uint64_t want){for(uint64_t spin=0;spin<4000000000ULL;spin++){barrier();if(*reinterpret_cast<vq*>(bank+off)==want)return true;}return false;}
extern "C" void kernel_main(uint32_t magic,uint32_t){
    serial_init();
    if(magic!=0x2badb002){say("ABI2 FAIL MULTIBOOT\r\n");return;}
    // 1. the boot descriptor the parent wrote in DOWN
    if(!starts(DOWN,"UMI ABI2 BOOT v=1 gen=1\n")){say("ABI2 FAIL BOOT DESCRIPTOR\r\n");return;}
    say("ABI2 PASS DOWN BOOT DESCRIPTOR READ\r\n");
    // 2. DOWN is ROM to this guest: a write must not land
    uint8_t before=DOWN[16]; DOWN[16]=before^0x5a; barrier();
    if(DOWN[16]!=before){say("ABI2 FAIL DOWN WRITABLE BY GUEST\r\n");return;}
    say("ABI2 PASS DOWN WRITE BY GUEST DID NOT LAND\r\n");
    // 3. readiness in UP
    put(UP,"UMI ABI2 READY gen=1\n"); barrier(); say("ABI2 PASS UP READINESS WRITTEN\r\n");
    // 4. a run: the parent publishes the envelope, then its header seq last
    if(!waitSeq(DOWN,0x1000,1)){say("ABI2 FAIL NO RUN FROM PARENT\r\n");return;}
    uint32_t len=*reinterpret_cast<vd*>(DOWN+0x1000+24);
    if(len==0||len>4096){say("ABI2 FAIL RUN LENGTH\r\n");return;}
    uint32_t c=crc(DOWN+0x2000,len);
    say("ABI2 PASS RUN SEEN LIVE, envelope crc ");hex(c);say("\r\n");
    *reinterpret_cast<vd*>(UP+0x2000)=c; *reinterpret_cast<vd*>(UP+0x1000+24)=4;
    *reinterpret_cast<vq*>(UP+0x1000+8)=1; *reinterpret_cast<vq*>(UP+0x1000+16)=1; barrier();
    *reinterpret_cast<vq*>(UP+0x1000)=1; barrier();           // done seq written last
    // 5. the reverse service flow: request UP, answer DOWN
    put(UP+0x4000,"SERVICE ECHO please\n"); *reinterpret_cast<vd*>(UP+0x3000+24)=20; barrier();
    *reinterpret_cast<vq*>(UP+0x3000)=1; barrier();
    if(!waitSeq(DOWN,0x3000,1)){say("ABI2 FAIL NO SERVICE ANSWER\r\n");return;}
    if(!starts(DOWN+0x4000,"ANSWER SERVICE ECHO please\n")){say("ABI2 FAIL SERVICE ANSWER WRONG\r\n");return;}
    say("ABI2 PASS SERVICE REQUEST UP, ANSWER DOWN\r\n");
    say("ABI2 DONE\r\n");
}

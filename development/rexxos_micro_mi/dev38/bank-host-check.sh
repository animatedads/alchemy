#!/bin/sh
# Architecture Tom Dyer. Implementation ChatGPT.
# Hosted transport fixture only; not a QEMU or ooRexx execution test.
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT HUP INT TERM
cp "$here/bank-entry.cpp" "$work/"
cd "$work"
cxx=${CXX:-g++}
"$cxx" -U_FORTIFY_SOURCE -m64 -O2 -ffreestanding -fno-builtin -fno-exceptions -fno-rtti -fno-stack-protector -fno-pic -fno-pie -mno-red-zone -Wall -Wextra -Werror -c bank-entry.cpp -o bank-entry.o
nm -u bank-entry.o
python3 - <<'PY'
from pathlib import Path
s=Path('bank-entry.cpp').read_text()
a='[[noreturn]] void finish(uint32_t v){asm volatile("outl %0,%1"::"a"(v),"Nd"(uint16_t(0xf4)):"memory");for(;;)asm volatile("cli; hlt");}'
assert s.count(a)==1
Path('bank-entry-host.cpp').write_text('#include <unistd.h>\n'+s.replace(a,'[[noreturn]] void finish(uint32_t v){_exit(int(v));}'))
PY
cat > bank-probe.cpp <<'EOF'
#include <sys/mman.h>
#include <sys/wait.h>
#include <unistd.h>
#include <signal.h>
#include <stdint.h>
#include <string.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
extern "C" void kernel_main(uint32_t,uint32_t);
extern "C" long umi_wire_io(long,long,void*,size_t);
static constexpr size_t N=16*1024*1024,H=4096,E=8192,A=20480,B=2097152;
static unsigned char *d=(unsigned char*)0x100000000ULL,*u=(unsigned char*)0x101000000ULL;
void set(unsigned char* p,uint64_t v){memcpy(p,&v,8);}
void pub(unsigned char* p,uint64_t v){__atomic_store_n((uint64_t*)p,v,__ATOMIC_RELEASE);}
uint64_t readword(unsigned char* p){return __atomic_load_n((uint64_t*)p,__ATOMIC_ACQUIRE);}
extern "C" int eh_host_main(){unsigned char in[49]; unsigned char out[64]{};if(umi_wire_io(0,0,in,49)!=49)return 20;memcpy(out,"UMIOUT01",8);memcpy(out+8,in+8,16);return umi_wire_io(1,1,out,64)==64?0:24;}
bool await(unsigned char* p,uint64_t n){for(int i=0;i<2000;i++){if(readword(p)==n)return true;usleep(1000);}return false;}
void test(const char* name,unsigned hold,bool wrong_ack,bool wrong_gen,bool trailing,bool dirty_ack){
 assert(mprotect(u,N,PROT_READ|PROT_WRITE)==0);memset(d,0,N);memset(u,0,N);
 memcpy(d,"UMIBNK01",8);set(d+8,7);set(d+16,N);set(d+24,hold);if(dirty_ack)set(d+A,7);
 pid_t child=fork();assert(child>=0);
 if(child==0){assert(mprotect(d,N,PROT_READ)==0);alarm(5);kernel_main(0x2badb002,0);_exit(99);}
 assert(mprotect(u,N,PROT_READ)==0);
 if(hold<=1&&!dirty_ack){assert(await(u+16,1));memcpy(d+B,"UMIIN001",8);set(d+B+8,wrong_gen?8:7);set(d+B+16,7);memcpy(d+E,"UMIWIRE1",8);set(d+E+8,trailing?50:49);set(d+H+8,7);set(d+H+16,7);set(d+H+24,16);pub(d+H,7);
 if(!wrong_gen&&!trailing&&hold==1){assert(await(u+H,7));int status;assert(waitpid(child,&status,WNOHANG)==0);assert(memcmp(u+B,"UMIOUT01",8)==0);pub(d+A,wrong_ack?8:7);}}
 int status=0;assert(waitpid(child,&status,0)==child);assert(WIFEXITED(status));bool ok=hold<=1&&!wrong_ack&&!wrong_gen&&!trailing&&!dirty_ack;assert(WEXITSTATUS(status)==(ok?16:17));if(ok)assert(readword(u+H)==7);printf("PASS %s\n",name);
}
int main(){assert(mmap(d,N,PROT_READ|PROT_WRITE,MAP_SHARED|MAP_ANONYMOUS|MAP_FIXED_NOREPLACE,-1,0)==d);assert(mmap(u,N,PROT_READ|PROT_WRITE,MAP_SHARED|MAP_ANONYMOUS|MAP_FIXED_NOREPLACE,-1,0)==u);test("legacy immediate exit",0,false,false,false,false);test("hold until exact ack",1,false,false,false,false);test("wrong ack refused",1,true,false,false,false);test("wrong generation refused",1,false,true,false,false);test("trailing request refused",1,false,false,true,false);test("invalid flag refused",2,false,false,false,false);test("prepublished ack refused",1,false,false,false,true);puts("7/7 hosted transport fixtures; synthetic runner only");}
EOF
"$cxx" -O2 -Wall -Wextra -Werror bank-entry-host.cpp bank-probe.cpp -o bank-probe
./bank-probe

#!/bin/sh
# Architecture: Tom Dyer. Implementation: ChatGPT.
# Build/run the real dev37 interpreter under the existing Multiboot bootstrap.
# Test-only, no ABI2 registration or security-boundary claim.
set -eu
if [ "$#" -ne 1 ]; then
    echo "usage: $0 /path/to/accepted/rexxos_micro_mi_v0.1-dev37" >&2
    exit 2
fi
base=$(cd "$1" && pwd)
: "${CXX:=g++}" "${LD:=ld}" "${OBJCOPY:=objcopy}" "${QEMU:=qemu-system-x86_64}" "${UMI_ACCEL:=tcg}"
case "$UMI_ACCEL" in tcg|kvm) ;; *) echo "UMI_ACCEL must be tcg or kvm" >&2; exit 2;; esac
work=$(mktemp -d)
echo "Private qualification directory: $work"
# Keep logs and generated ELFs for inspection; never modify accepted dev37.
cp -a "$base/." "$work/"
cd "$work"
sh commissioning/prepare-binaries.sh
sha256sum -c commissioning/dev36-compiler-archives.sha256
mkdir -p build/qemu-native
out=build/qemu-native
# Replace exactly one host transport implementation; do not alter Rexx fixtures.
python3 - "$out" <<'PY'
from pathlib import Path
import sys
src = Path("tests/native_full_test.cpp").read_text()
old = 'bool sink(void*,int fd,const char* p,size_t n){long rc;asm volatile("syscall":"=a"(rc):"a"(1L),"D"(long(fd)),"S"(p),"d"(n):"rcx","r11","memory");return rc==long(n);}'
new = 'bool sink(void*,int fd,const char* p,size_t n){return umi_qemu_sink(fd,p,n);}'
if src.count(old) != 1:
    raise SystemExit("Unexpected dev37 transport source; refusing substitution")
src = 'extern "C" bool umi_qemu_sink(int,const char*,__SIZE_TYPE__);\n' + src.replace(old,new)
Path(sys.argv[1],"native_full_guest.cpp").write_text(src)
PY
cat >"$out/guest_entry.cpp" <<'CPP'
#include <stdint.h>
#include <stddef.h>
extern "C" int eh_host_main();
namespace {
constexpr uint16_t serial=0x3f8;
void outb(uint16_t p,uint8_t v){asm volatile("outb %0,%1"::"a"(v),"Nd"(p):"memory");}
uint8_t inb(uint16_t p){uint8_t v;asm volatile("inb %1,%0":"=a"(v):"Nd"(p):"memory");return v;}
void init_serial(){
    outb(serial+1,0);outb(serial+3,0x80);outb(serial,1);
    outb(serial+1,0);outb(serial+3,3);outb(serial+2,0xc7);outb(serial+4,0x0b);
}
bool put(uint8_t c){
    for(unsigned i=0;i<1000000;++i){
        if(inb(serial+5)&0x20){outb(serial,c);return true;}
        asm volatile("pause");
    }
    return false;
}
bool message(const char* s){while(*s){if(!put(uint8_t(*s++)))return false;}return true;}
[[noreturn]] void finish(bool ok){
    // isa-debug-exit is qualification-only; QEMU status 33=pass, 35=fail.
    uint32_t value=ok?0x10:0x11;
    asm volatile("outl %0,%1"::"a"(value),"Nd"(uint16_t(0xf4)):"memory");
    for(;;)asm volatile("cli; hlt");
}
}
extern "C" bool umi_qemu_sink(int fd,const char* p,size_t n){
    if((fd!=1&&fd!=2)||(!p&&n))return false;
    for(size_t i=0;i<n;++i)if(!put(uint8_t(p[i])))return false;
    return true;
}
extern "C" void kernel_main(uint32_t magic,uint32_t){
    init_serial();
    if(magic!=0x2badb002u){message("UMI NATIVE QEMU BAD MULTIBOOT\n");finish(false);}
    if(!message("UMI NATIVE QEMU START\n"))finish(false);
    const int rc=eh_host_main();
    const bool ok=rc==0;
    if(!message(ok?"UMI NATIVE QEMU PASS\n":"UMI NATIVE QEMU FAIL\n"))finish(false);
    finish(ok);
}
CPP
flags='-m64 -O2 -ffreestanding -fno-builtin -fno-exceptions -fno-rtti -fno-stack-protector -fno-pic -fno-pie -mno-red-zone -Wall -Wextra -Werror'
up="$PWD/commissioning/upstream-r13938"
(cd "$up" && sha256sum -c headers.sha256) || exit 1
$CXX $flags -c "$out/guest_entry.cpp" -o "$out/guest_entry.o"
$CXX -m64 -c src/boot.S -o "$out/boot.o"
$CXX $flags -Iport -c port/NativeBoundary.cpp -o "$out/native-boundary.o"
$CXX -c tests/native_full_image.S -o "$out/image.o"
for mode in core personality json; do
    opt=''
    case "$mode" in
        personality) opt=-DUMI_PERSONALITY_PROBE;;
        json) opt=-DUMI_JSON_SUITE;;
    esac
    $CXX $flags $opt -Iport -Isrc -I"$up/api" -I"$up/api/platform/unix" -c "$out/native_full_guest.cpp" -o "$out/$mode.o"
    $LD -m elf_x86_64 --eh-frame-hdr -T tests/eh_host.ld -o "$out/$mode.elf64" \
        "$out/boot.o" "$out/guest_entry.o" "$out/$mode.o" "$out/image.o" \
        commissioning/dev36-compiler-archives.o "$out/native-boundary.o"
    test -z "$(nm -u "$out/$mode.elf64")"
    if readelf -lW "$out/$mode.elf64" | grep -q INTERP; then
        echo 'Unexpected dynamic interpreter' >&2; exit 1
    fi
    $OBJCOPY -O elf32-i386 "$out/$mode.elf64" "$out/$mode.elf"
    sha256sum "$out/$mode.elf64" "$out/$mode.elf"
done
if ! command -v "$QEMU" >/dev/null 2>&1; then
    echo "QEMU absent; static guest build only; boot UNQUALIFIED" >&2
    exit 77
fi
"$QEMU" --version
echo "Requested accelerator: $UMI_ACCEL"
for mode in core personality json; do
    rc=0
    timeout -k 5 90 "$QEMU" -machine "pc,accel=$UMI_ACCEL" -m 128M -smp 1 \
        -display none -serial stdio -monitor none -nic none -no-reboot \
        -device isa-debug-exit,iobase=0xf4,iosize=0x04 \
        -kernel "$out/$mode.elf" >"$out/$mode.log" 2>&1 || rc=$?
    echo "$mode: QEMU exit $rc"
    tail -8 "$out/$mode.log"
    test "$rc" -eq 33
    grep -Fxq 'UMI NATIVE QEMU START' "$out/$mode.log"
    grep -Fxq 'UMI NATIVE QEMU PASS' "$out/$mode.log"
    grep -Fq 'PASS 1000 entropy boundary suites' "$out/$mode.log"
    case "$mode" in
        core) grep -Fq 'PASS actual native interpreter class/method/array result 42' "$out/$mode.log";;
        personality) grep -Fq 'PASS actual native interpreter JSON and regex result 42' "$out/$mode.log";;
        json) grep -Fq 'Results: 284 / 284 passed, 0 failed' "$out/$mode.log";;
    esac
done
echo "PASS three native interpreter QEMU commissioning witnesses"
echo "Logs and ELFs: $work/$out"

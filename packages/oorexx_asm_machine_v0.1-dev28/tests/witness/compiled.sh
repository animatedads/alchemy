#!/bin/sh
# compiled.sh [CHIP...] - C through each chip's own compiler, run by the emulator from the same bytes,
# against the answer of this processor.  Chips whose compiler is not installed are skipped and named.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  x86-64 Linux with gcc.
cd "$(dirname "$0")" || exit 2
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; bad=0
export REXX_PATH="$PWD/../../src:$REXX_PATH"
[ $# = 0 ] && set -- x86-64 x86-64-sse x86-64-fp riscv32 riscv32c ch32v003 arm thumb mos6502 z80 mcs51 atmega328p atmega2560 stm32f103cb ppc64
echo 'SECTIONS{ .text BASE : { *(.text.entry) *(.text*) *(.glue_7*) *(.rodata* .srodata*) *(.data* .sdata*) } /DISCARD/ : {*(.comment .note* .ARM* .riscv* .eh_frame*)} }' > "$W/ld"
gcc -DNATIVE -o "$W/n32" compiled.c && gcc -DNATIVE -o "$W/n16" compiled8.c || exit 2
n32=$("$W/n32"); n16=$("$W/n16"); echo "this processor: compiled.c $n32, compiled8.c $n16"
show(){ # name, expected, emulator arguments
  l=$1; e=$2; shift 2; b=$(rexx run_bytes.rex "$@" 2>"$W/how"); v=MATCH; [ "$b" = "$e" ] || { v="DIFFERENT, $b"; bad=1; }
  echo "$l: $v, $(cat "$W/how")"; }
F="-ffunction-sections -ffreestanding -fno-asynchronous-unwind-tables -fno-stack-protector -nostartfiles"
for chip; do
  S=compiled.c; e32=$n32
  case $chip in
    x86-64-sse) P=; X="-fcf-protection=none -fno-pic"; B=401000;;
    x86-64-fp) P=; X="-fcf-protection=none -fno-pic -ffp-contract=off"; B=401000; S=compiledfp.c
      gcc -O0 -ffp-contract=off -DNATIVE -o "$W/nfp" compiledfp.c || exit 2; e32=$("$W/nfp");;
    x86-64) P=; X="-mno-sse -mno-mmx -mno-80387 -fcf-protection=none -fno-tree-vectorize -fno-pic"; B=401000;;
    riscv32) P=riscv64-unknown-elf-; X="-march=rv32ima -mabi=ilp32 -mno-relax"; B=10000;;
    riscv32c) P=riscv64-unknown-elf-; X="-march=rv32imac -mabi=ilp32 -mno-relax"; B=10000;;
    ch32v003) P=riscv64-unknown-elf-; X="-march=rv32ec -mabi=ilp32e -mno-relax"; B=0;;
    arm) P=arm-none-eabi-; X="-mcpu=arm7tdmi -marm"; B=10000;;
    thumb) P=arm-none-eabi-; X="-mcpu=arm7tdmi -mthumb"; B=10000;;
    mos6502)
      command -v cl65 >/dev/null || { echo "mos6502: skipped, no cc65"; continue; }
      for o in "" -O -Oirs; do
        cc65 $o -t none --cpu 6502 -o "$W/s.s" compiled8.c && ca65 -o "$W/s.o" "$W/s.s" && ca65 -o "$W/c.o" cc65_start.s || exit 2
        ld65 -C cc65.cfg -o "$W/b" "$W/c.o" "$W/s.o" none.lib || exit 2
        show "mos6502 cc65 $o" "$n16" "$W/b" 6502 0800 4096
      done; continue;;
    z80)
      command -v sdcc >/dev/null || { echo "z80: skipped, no sdcc"; continue; }
      printf '\t.area _HEADER (ABS)\n\t.globl _entry\n\t.org 0x100\n\tjp _entry\n' > "$W/h.asm"; sdasz80 -o "$W/h.rel" "$W/h.asm"
      for o in --opt-code-size --opt-code-speed; do
        (cd "$W" && sdcc -mz80 $o -c -o s.rel "$OLDPWD/compiled8.c" && sdcc -mz80 --no-std-crt0 --code-loc 0x110 --data-loc 0x4000 -o s.ihx h.rel s.rel) || exit 2
        objcopy -I ihex -O binary "$W/s.ihx" "$W/b"; pad=$((0x4200-0x100-$(wc -c < "$W/b")))
        show "z80 sdcc $o" "$n16" "$W/b" z80 0100 $pad
      done; continue;;
    atmega*)
      command -v avr-gcc >/dev/null || { echo "$chip: skipped, no avr-gcc"; continue; }
      for o in -O0 -O1 -O2 -O3 -Os; do
        printf 'unsigned short entry(void);int main(void){return entry();}' > "$W/m.c"
        avr-gcc -mmcu=$chip $o -o "$W/a.elf" compiled8.c "$W/m.c" || exit 2
        b=$(rexx ../../asm.rex witness "$W/a.elf" --entry entry --steps 900000 | cut -f1,2 | tr '\t' ' '); v=MATCH; [ "$b" = "RETURN $n16" ] || { v="DIFFERENT, $b"; bad=1; }
        echo "$chip avr-gcc $o: $v"
      done
      continue;;
    stm32f103cb)
      command -v arm-none-eabi-gcc >/dev/null || { echo "$chip: skipped, no arm-none-eabi-gcc"; continue; }
      cat > "$W/m.c" <<'C'
unsigned entry(void); extern unsigned _data_start,_data,_edata,_bss,_ebss,_stack;
static void call(int n,const void*p){register int r0 __asm("r0")=n;register const void*r1 __asm("r1")=p;__asm volatile("bkpt 0xAB":"+r"(r0):"r"(r1):"memory");}
void Reset_Handler(void){for(unsigned*a=&_data_start,*b=&_data;b<&_edata;)*b++=*a++;for(unsigned*b=&_bss;b<&_ebss;)*b++=0;
 static char b[9];unsigned v=entry();for(int i=0;i<8;i++)b[i]="0123456789abcdef"[v>>(28-4*i)&15];call(4,b);call(0x18,(void*)0x20026);}
__attribute__((section(".vectors"),used))void*const vectors[2]={&_stack,Reset_Handler};
C
      for o in -O0 -O1 -O2 -O3 -Os; do
        arm-none-eabi-gcc -mcpu=cortex-m3 -mthumb $o $F -T ../../examples/stm32f103.ld -Wl,--no-warn-rwx-segments -o "$W/a.elf" compiled.c "$W/m.c" -lgcc || exit 2
        b=$(rexx ../../asm.rex run "$W/a.elf" --steps 900000 | grep -E '^[0-9a-f]{8}$'); v=MATCH; [ "$b" = "$(printf %08x $n32)" ] || { v="DIFFERENT, $b"; bad=1; }
        echo "$chip arm-none-eabi-gcc $o: $v"
      done
      continue;;
    ppc64)      # clang and lld; the entry is reached with its own address in r12, as the ELF V2 ABI says
      command -v clang >/dev/null && command -v ld.lld >/dev/null && clang --target=powerpc64-unknown-linux-gnu -x c -c -o /dev/null /dev/null 2>/dev/null || { echo "ppc64: skipped, no clang with a PowerPC target and lld"; continue; }
      gcc -DNATIVE -o "$W/n64" compiled64.c || exit 2; n64=$("$W/n64"); echo "this processor: compiled64.c $n64"
      echo 'SECTIONS{ .text 0x10000000 : { *(.text.entry) *(.text*) *(.rodata*) *(.data*) *(.toc*) *(.got*) *(.bss*) } /DISCARD/ : {*(.comment .note* .eh_frame* .PPC.EMB*)} }' > "$W/p.ld"
      for cpu in pwr7 pwr9; do for o in -O0 -O1 -O2 -O3 -Os; do for S in compiled.c compiled64.c; do
        clang --target=powerpc64-unknown-linux-gnu -mabi=elfv2 -mcpu=$cpu -mno-altivec -mno-vsx -msoft-float $o $F -fno-pic -c -o "$W/c.o" $S && ld.lld -T "$W/p.ld" -e entry --build-id=none -o "$W/e" "$W/c.o" 2>/dev/null && llvm-objcopy -O binary -j .text "$W/e" "$W/b" || exit 2
        e=$n32; [ $S = compiled64.c ] && e=$n64
        show "ppc64 clang $cpu $o $S" "$e" "$W/b" ppc64 10000000
        # the same C as the text that clang writes, through this chip's own assembler: the TOC, local entries, the directives
        clang --target=powerpc64-unknown-linux-gnu -mabi=elfv2 -mcpu=$cpu -mno-altivec -mno-vsx -msoft-float $o $F -fno-pic -S -o "$W/c.s" $S 2>/dev/null || exit 2
        b=$(rexx run_text.rex "$W/c.s" ppc64 entry 2>"$W/how"); v=MATCH; [ "$b" = "$e" ] || { v="DIFFERENT, $b"; bad=1; }
        echo "ppc64 clang $cpu $o $S as text: $v, $(cat "$W/how")"
      done; done; done; continue;;
    mcs51)
      command -v sdcc >/dev/null || { echo "mcs51: skipped, no sdcc"; continue; }
      for o in --model-medium --model-large "--model-large --stack-auto --opt-code-speed"; do
        for f in compiled8 start8051; do sdcc -mmcs51 $o -c -o "$W/$f.rel" $f.c || exit 2; done
        (cd "$W" && sdcc -mmcs51 $o -o s.ihx start8051.rel compiled8.rel) || exit 2
        objcopy -I ihex -O binary "$W/s.ihx" "$W/b"
        show "mcs51 sdcc $o" "$n16" "$W/b" mcs51 0
      done; continue;;
  esac
  command -v ${P}gcc >/dev/null || { echo "$chip: skipped, no ${P}gcc"; continue; }
  sed "s/BASE/0x$B/" "$W/ld" > "$W/l.ld"
  for o in -O0 -O1 -O2 -O3 -Os; do
    ${P}gcc $o $X $F -c -o "$W/c.o" $S && ${P}gcc $X $F -nostdlib -static -Wl,-T,"$W/l.ld",-e,entry,--build-id=none -o "$W/e" "$W/c.o" $(${P}gcc $X -print-libgcc-file-name) && ${P}objcopy -O binary -j .text "$W/e" "$W/b" || exit 2
    show "$chip $o" "$e32" "$W/b" $(echo $chip | sed "s/32c/32/; s/-sse//; s/-fp//") $B
  done
done
exit $bad

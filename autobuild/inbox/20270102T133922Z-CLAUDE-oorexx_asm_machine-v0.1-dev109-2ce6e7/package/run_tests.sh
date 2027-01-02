#!/bin/sh
# run_tests.sh [witness] - Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
cd "$(dirname "$0")" || exit 2
REXX_PATH="$PWD/src:$REXX_PATH"; export REXX_PATH
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; bad=0
# the estate bans "+0" behind a value: it reads as a cast and is none.  trunc and format say what is meant.
if grep -n "[A-Za-z0-9_)\]]+0\b" src/*.cls asm.rex; then echo "FAILED: +0 behind a value in the lines above"; bad=1; fi
n=4; m=6
[ "$1" = witness ] && { n=30; m=60; }
echo "1 the suite"; rexx tests/test_machine.rex || bad=1
echo "1b the newer chips"; rexx tests/test_chips.rex || bad=1
for k in riscv ch32 arm thumb; do rexx tests/witness/random_chip.rex $k $((n/2)) 1 "$W/$k" || bad=1; done
echo "1d SSE, linked programs, kept refusals, freezing"; rexx tests/test_programs.rex || bad=1
echo "1e runs as pure functions, engines without files, recordings"; rexx tests/test_run.rex || bad=1
echo "1f virtual commands: the switch on against the switch off"; rexx tests/test_sprint.rex || bad=1; rexx tests/test_quick.rex || bad=1; rexx tests/test_virtcomm.rex || bad=1; rexx tests/witness/virtcomm.rex $((n*10)) 1 || bad=1
echo "1f2 virtual commands: loops a program writes out itself, snapped against stepped"; rexx tests/test_virtloop.rex || bad=1; rexx tests/witness/virtloop.rex $((n*8)) 1 || bad=1
echo "1g whole microcontrollers"; rexx tests/test_soc.rex || bad=1; rexx tests/test_stm32.rex || bad=1; rexx tests/witness/random_m3.rex $((n/2)) 1 "$W/m3" || bad=1; for k in atmega328p atmega2560; do rexx tests/witness/random_avr.rex $((n/2)) 1 - $k || bad=1; done
echo "1h the Machine Interface"; rexx tests/test_mi.rex || bad=1; rexx tests/test_mi_more.rex || bad=1; rexx tests/test_mi_calls.rex || bad=1; rexx tests/test_mi_objects.rex || bad=1; rexx tests/test_cl.rex || bad=1; rexx tests/test_rpg.rex || bad=1; rexx tests/test_rpg_tlookup.rex || bad=1; rexx tests/test_rpg_rename.rex || bad=1; rexx tests/test_rpg_kds.rex || bad=1; rexx tests/test_rpg_nopass.rex || bad=1; rexx tests/test_rpg_dev85.rex || bad=1; rexx tests/test_rpg_dev86.rex || bad=1; rexx tests/test_rpg_dev87.rex || bad=1; rexx tests/test_rpg_dev88.rex || bad=1; rexx tests/test_rpg_dev89.rex || bad=1; rexx tests/test_rpg_dev90.rex || bad=1; rexx tests/test_rpg_dev91.rex || bad=1; rexx tests/test_rpg_dev92.rex || bad=1; rexx tests/test_rpg_dev93.rex || bad=1; rexx tests/test_rpg_dev94.rex || bad=1; rexx tests/test_rpg_dev95.rex || bad=1; rexx tests/test_rpg_dev96.rex || bad=1; rexx tests/test_rpg_dev97.rex || bad=1; rexx tests/test_rpg_dev98.rex || bad=1; rexx tests/test_rpg_dev99.rex || bad=1; rexx tests/test_rpg_dev100.rex || bad=1; rexx tests/test_rpg_dev101.rex || bad=1; rexx tests/test_rpg_dev102.rex || bad=1; rexx tests/test_rpg_dev103.rex || bad=1; rexx tests/test_rpg_dev104.rex || bad=1; rexx tests/test_rpg_dev105.rex || bad=1; rexx tests/test_rpg_dev106.rex || bad=1; rexx tests/test_rpg_dev107.rex || bad=1; rexx tests/test_rpg_dev108.rex || bad=1; rexx tests/test_rpg_dev109.rex || bad=1; rexx tests/test_dtaq.rex || bad=1; rexx tests/test_x86_flags.rex || bad=1; rexx tests/test_cobol.rex || bad=1; rexx tests/test_held.rex || bad=1; rexx tests/test_readpe.rex || bad=1; rexx tests/test_rpg_error.rex || bad=1; rexx tests/test_rpg4.rex || bad=1; rexx tests/test_subfile.rex || bad=1; rexx tests/test_gddm.rex || bad=1; rexx tests/test_commander.rex || bad=1; rexx tests/test_again.rex || bad=1; rexx tests/test_likeds.rex || bad=1; rexx tests/test_commit.rex || bad=1; rexx tests/test_dds_pf.rex || bad=1; rexx tests/test_joblog.rex || bad=1; rexx tests/test_rpg4_files.rex || bad=1; rexx tests/test_rpg4_free_files.rex || bad=1; rexx tests/test_rpg4_strict.rex || bad=1; rexx tests/test_rpg4_rules.rex || bad=1; rexx tests/test_rpg4_flylo.rex || bad=1; rexx tests/test_host_programs.rex || bad=1; rexx tests/witness/mi_index.rex $((n*20)) 1 "$W/mix" || bad=1; rexx tests/witness/mi_numbers.rex $((n*20)) 1 "$W/mi" || bad=1; if command -v python3 >/dev/null; then python3 tests/witness/mi_numbers.py "$W/mi" || bad=1; python3 tests/witness/mi_index.py "$W/mix" || bad=1; rexx tests/witness/rpg_numbers.rex $((n+2)) 1 > "$W/rpg"; python3 tests/witness/rpg_numbers.py < "$W/rpg" || bad=1; rexx tests/witness/rpg_edit.rex $((n+2)) 1 > "$W/rpe"; python3 tests/witness/rpg_edit.py < "$W/rpe" || bad=1; rexx tests/witness/rpg4_numbers.rex $((n+2)) 1 > "$W/rp4"; python3 tests/witness/rpg4_numbers.py < "$W/rp4" || bad=1; fi
echo "1i the ppc64 chip: its suite, random instructions run and taken back, unknown bytes never claimed, LLVM, Ghidra and QEMU where they are installed"
rexx tests/test_ppc.rex || bad=1; rexx tests/test_ppc_quick.rex || bad=1; rexx tests/test_ppc_quick_unsigned.rex || bad=1; rexx tests/test_door.rex || bad=1; rexx tests/test_process.rex || bad=1; rexx tests/test_ppc_float.rex || bad=1; rexx tests/test_ppc_fpu.rex || bad=1; rexx tests/test_libc.rex || bad=1; rexx tests/test_libc_float.rex || bad=1; rexx tests/test_host_gifts.rex || bad=1; rexx tests/test_dir.rex || bad=1; rexx tests/test_life.rex || bad=1; rexx tests/test_jump.rex || bad=1; rexx tests/test_vector.rex || bad=1; rexx tests/test_vfloat.rex || bad=1; rexx tests/test_ppc_vfloat_quick.rex || bad=1; rexx tests/test_ppc_vsx.rex || bad=1; rexx tests/test_ppc_larx.rex || bad=1; rexx tests/witness/random_ppc.rex $((n/2)) 1 "$W/ppc" || bad=1; rexx tests/witness/unknown_ppc.rex $((n/2)) 1 || bad=1
if command -v llvm-mc >/dev/null && command -v llvm-objcopy >/dev/null && command -v python3 >/dev/null; then python3 tests/witness/asm_ppc.py "$W/ppc" || bad=1; else echo "skipped: no llvm-mc here for the ppc64 assembler"; fi
if python3 -c "import pypcode" 2>/dev/null; then python3 tests/witness/ghidra_ppc.py "$W/ppc" || bad=1; else echo "skipped: no pypcode for python3 here (pip install pypcode) for the ppc64 chip against Ghidra's description"; fi
if python3 -c "import unicorn" 2>/dev/null && command -v clang >/dev/null && command -v llvm-objcopy >/dev/null; then python3 tests/witness/float_ppc.py $((n*5)) 1 || bad=1; else echo "skipped: no unicorn for python3, or no clang, here for the floating point of the ppc64 chip on QEMU"; fi
if python3 -c "import unicorn" 2>/dev/null; then python3 tests/witness/unicorn_ppc.py "$W/ppc" || bad=1; else echo "skipped: no unicorn for python3 here (pip install unicorn) for the ppc64 chip on QEMU"; fi
if [ -n "$OPENRPG" ]; then echo "1j RPG IV against the lines of a real IBM i, from the OpenRPG project in $OPENRPG"; rexx tests/witness/openrpg.rex "$OPENRPG" | tail -2 || bad=1; fi
if [ -n "$CORNERMAN_SOURCES" ]; then echo "1l the sources that Haiku and Sonnet wrote in the Cornerman trial, from $CORNERMAN_SOURCES: each does what tests/data/cornerman_sources.expected says, and none runs for ever"; rexx tests/witness/cornerman_sources.rex "$CORNERMAN_SOURCES" tests/data/cornerman_sources.expected | tail -3 || bad=1; fi
if [ -n "$SCREEN_DESIGNER" ]; then echo "1k CALL 'GDDM' from RPG on the screen designer's graphics, from $SCREEN_DESIGNER (its packages must be on REXX_PATH)"; rexx tests/witness/gddm_designer.rex "$SCREEN_DESIGNER/plugins" || bad=1; fi
echo "1f an FPGA behind each chip"; rexx tests/test_fpga.rex || bad=1
rexx tests/witness/random_fpga.rex $n 1 "$W" || bad=1; rexx tests/witness/fuzz_netlist.rex $((n*20)) 1 || bad=1
echo "1c random 8051 instructions, run and taken back, and on uCsim where it is installed"; rexx tests/witness/ucsim_8051.rex $((n/2)) 1 "$W" || bad=1
echo "2 random x86-64 instructions, run and taken back"; rexx tests/witness/random_x86.rex $n 1 "$W/x" || bad=1
echo "2b x86-64 bits without a value: never claimed to be known"; rexx tests/witness/unknown_x86.rex $((n*6)) 1 || bad=1; rexx tests/witness/unknown_sse.rex $((n/3)) 1 || bad=1
echo "3 random MC68000 instructions, run and taken back"; rexx tests/witness/random_m68k.rex $m 1 "$W/m" || bad=1
if [ "$1" = witness ]; then
  echo "3b the bus of the FPGA against the design as written, and against a placed bitstream"
  if command -v iverilog >/dev/null; then rexx tests/witness/fpga_bus.rex "$W" || bad=1; sh tests/witness/fpga_placed.sh "$W" 2>/dev/null || bad=1; else echo "skipped: no Icarus Verilog here"; fi
  echo "3c the ATmega chips on simavr"; sh tests/witness/soc.sh "$W" || bad=1
  echo "3d the STM32F103 on QEMU, its assembler against GNU as"; sh tests/witness/stm32.sh "$W" || bad=1; sh tests/witness/asm_m3.sh "$W" 8 1 2>/dev/null || bad=1; sh tests/witness/hal.sh "$W" || bad=1
  echo "4 the x86-64 instructions on this processor"
  gcc -O1 -o "$W/native" tests/witness/native_x86.c && "$W/native" "$W/x" || bad=1
  echo "5 C through each chip's own compiler"; sh tests/witness/compiled.sh || bad=1
  echo "5b linked programs, frozen on the way, and damaged files"; sh tests/witness/elf.sh || bad=1
  if [ -n "$UNICORN" ]; then
    echo "6 the MC68000 instructions on QEMU"
    gcc -I"$UNICORN/include" -o "$W/qemu" tests/witness/qemu_m68k.c "$UNICORN"/lib/libunicorn.so.2 -Wl,-rpath,"$UNICORN/lib" && "$W/qemu" "$W/m" > "$W/q" || bad=1
    grep -v "QEMU defect: memory shift" "$W/q" | tail -9
    gcc -I"$UNICORN/include" -o "$W/uchip" tests/witness/unicorn_chip.c "$UNICORN"/lib/libunicorn.so.2 -Wl,-rpath,"$UNICORN/lib" || bad=1
    gcc -I"$UNICORN/include" -o "$W/um3" tests/witness/unicorn_m3.c "$UNICORN"/lib/libunicorn.so.2 -Wl,-rpath,"$UNICORN/lib" && "$W/um3" "$W/m3" || bad=1
    for k in riscv ch32 arm thumb; do "$W/uchip" $k "$W/$k" | tail -4; "$W/uchip" $k "$W/$k" >/dev/null || bad=1; done
  else echo "6 skipped: set UNICORN to the folder of the unicorn package (pip install unicorn) for the MC68000 witness"; fi
  echo "6b every 16-bit RISC-V code, there and back"; for k in riscv32 ch32v003; do rexx tests/witness/short_forms.rex $k "$W/s" || bad=1; done
  if [ -n "$VECTORS" ]; then
    echo "7 hardware vectors, folder made by tests/witness/vectors.sh"
    for k in 6502 z80; do rexx tests/witness/vectors.rex $k "$VECTORS/$k" 30 || bad=1; done
  else echo "7 skipped: set VECTORS to a folder made by tests/witness/vectors.sh"; fi
fi
[ $bad = 0 ] && echo PASS || echo FAIL
exit $bad

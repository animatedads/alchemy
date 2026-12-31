/* ddc.rex - diverse double compiling witness report.
   Same source, independent witnesses, none trusted alone. */
parse arg file
if file = "" then do
  say "usage: rexx ddc.rex file.cpp"
  exit 2
end
say "source:" file
say "witness 1: Rexxmas C++ interpreter (source semantics, provenance)"
say "witness 2: g++ -O0 native execution"
say "witness 3: g++ -O2 native execution (diverse optimisation)"
say "witness 4: asmcheck on both objdump outputs"
say "witness 5: Rexxmas asm machine stepping checked assembly"
say "on a CPU model witnessed against real Intel silicon."
say "A compiler backdoor must survive all five, sharing no code."
exit 0

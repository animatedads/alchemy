/* speed.rex [JOB ...] - how fast ChatGPT's published native guest is where it runs now.
   Architecture: Tom Dyer. Guest: ChatGPT. Code: Claude (Opus 5.6), 24 Dec 2026, lane
   cornerman-browser. Three small jobs (objects, strings, sums) and an empty one, the
   best of three each. Run it once with the guest as a process, once in QEMU, and
   compare. The parent is the grid emulator's UmiNativeHost; its settings:
     as a process   GRID_UMI_GUEST=native GRID_UMI_NATIVE=native-emulator.elf
     in QEMU        GRID_UMI_GUEST=bank GRID_UMI_ACCEL=kvm (or tcg) GRID_UMI_BOOT=rom
                    GRID_UMI_BANK_BUNDLE, GRID_UMI_QEMU, GRID_UMI_BIOS                 */
parse arg jobs
if jobs == "" then jobs = "empty objects strings sums"
src = "::routine empty public" || "0a"x || "return 'x'" || "0a"x || -
 "::routine objects public" || "0a"x || "s=0; d=.directory~new; do i=1 to 60000; n=.Node~new(i); d[i//500]=n; s=s+n~next(3); end; return s" || "0a"x || -
 "::routine strings public" || "0a"x || "b=.mutablebuffer~new; do i=1 to 60000; t='name'i'=value;'; p=t~pos('='); b~append(t~left(p-1)~upper, t~substr(p+1)~strip); if b~length>100000 then b=.mutablebuffer~new; end; return b~length" || "0a"x || -
 "::routine sums public" || "0a"x || "s=0; do i=1 to 400000; s=(s*7+i)//1000003; end; return s" || "0a"x || -
 "::class Node" || "0a"x || "::method init; expose v; use arg v" || "0a"x || "::method next; expose v; use arg k; return v//k" || "0a"x
h = .UmiNativeHost~new("q", "/tmp/umi/q" || SysQueryProcess("PID"), 16)
g = h~start; sha = h~load(src)
do j over jobs~makeArray(" ")
  best = 9999
  do 3
    call time "R"
    r = h~run(sha, j, "J", 1, 1, "x", 280000)
    best = min(best, time("E"))
  end
  say j r~status r~msg r~output~left(20) best~format(,2) "s"
end
h~stop
::requires "UmiNativeHost.cls"
::requires "UmiHost.cls"

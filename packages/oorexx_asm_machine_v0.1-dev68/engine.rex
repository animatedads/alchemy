/* engine.rex CHIP [FILE] [fpga] - one source text that runs machines of one chip where there are no files, as in a µMI.
 *   Entry: asmRun(request, job, step) -> recording, see src/AsmRun.cls.  Load it with UmiHost~load.
 * The assemblers, the ELF reader and the other chips stay at home: assembly and reading happen before the run.
 * Comments and indentation are left out, because memory is short where this text goes.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg chip file more .
if file="fpga" then do; more=file; file=""; end
if chip="" then do; say "rexx engine.rex CHIP [FILE] [fpga]     chips:" .AsmMachines~chips~toString("L"," "); exit 1; end
t=.AsmEngine~text(chip,more="fpga")
if file="" then file="asm-engine-"chip".rex"
s=.stream~new(file); s~open("write replace"); s~charout(t); s~close
say file":" t~length "bytes, SHA-256" sha256(t~makearray("0A"x))
::requires "src/AsmEngine.cls"

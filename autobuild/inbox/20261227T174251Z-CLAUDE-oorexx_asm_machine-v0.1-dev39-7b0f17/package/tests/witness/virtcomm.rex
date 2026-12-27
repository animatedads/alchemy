/* virtcomm.rex - the witness for virtual commands on x86-64.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * The same program runs two times: with virtcomm on, where a repeated move or fill is one snap, and with virtcomm off, where a step is
 * one element.  Behind both runs the registers, the flags and every byte of the buffer, with what is known of it, must be the same.
 * Then the run with virtcomm on is stepped back to its beginning, and the buffer must be as it was.
 * Use:  rexx tests/witness/virtcomm.rex COUNT SEED */
parse arg count seed .
if count="" then count=200; if seed="" then seed=1
call random 1,1,seed
differ=0; snapped=0; byElement=0; ended=0; most=0; nl="0A"x
do k=1 to count
  n=word("1 2 4 8",random(1,4)); suffix=word("b w d q",pos(n,"1248")); what=word("movs stos",random(1,2)); back=(random(1,4)=1)
  size=512; c=random(0,40); if random(1,10)=1 then c=random(0,size%n%2)
  /* places: now and then they lie over each other, and now and then the count runs out of the buffer */
  room=size-c*n; a=random(0,max(0,room)); b=random(0,max(0,room)); if random(1,8)=1 then b=a+random(-3,3)*n; if b<0 then b=0
  if random(1,25)=1 then c=c+size
  if back then do; a=a+(c-1)*n; b=b+(c-1)*n; if c=0 then do; a=a+0; end; end
  t="section .data"nl"buf: times" size "db 0"nl"section .text"nl"global _start"nl"_start:"nl
  t=t"  lea rdi, [buf]"nl"  mov ecx," size nl"  mov al, 7"nl".f: mov [rdi], cl"nl"  inc rdi"nl"  dec ecx"nl"  jnz .f"nl      /* a pattern in the buffer */
  if back then t=t"  std"nl; else t=t"  cld"nl
  t=t"  lea rsi, [buf+"a"]"nl"  lea rdi, [buf+"||b"]"nl"  mov rax, 0x1122334455667788"nl"  mov ecx," c nl"  rep" what||suffix nl"  cld"nl"  mov eax, 60"nl"  xor edi, edi"nl"  syscall"nl
  on=final(t,.true,size); off=final(t,.false,size)
  if on[1]\==off[1] then do; differ=differ+1; say "DIFFERS case" k":" what||suffix "count" c "from" a "to" b "backward" back; say "  on :" on[1]~left(300); say "  off:" off[1]~left(300); end
  if on[2]\=="" then do; differ=differ+1; say "DIFFERS case" k": stepped back, the buffer is not as it was:" on[2]; end
  if on[3] then ended=ended+1; else if on[4]<off[4] then snapped=snapped+1; else byElement=byElement+1
  most=max(most,off[4]-on[4])
end
say count "repeated moves and fills, virtcomm on against virtcomm off:" differ "differ;" snapped "in fewer steps with virtcomm on," byElement "in the same number of steps (no element, or one),",
    ended "ended in the same refusal; the longest took" most "steps fewer"
exit differ>0

final: procedure
  use arg text,virt,size
  m=.AsmMachines~build("x86-64",text); m~virtcomm=virt; b=m~program~symbols["buf"]; first=m~memory~peek(b,size)
  m~run(400000); t=m~status
  /* a move that runs out of memory is refused: with virtcomm on the snap is one step and nothing of it stays; with virtcomm off the elements
     before the wrong one are done, as on the chip.  So for a refusal only its name is compared. */
  if m~fault\==.nil then return .array~of(t m~fault~code,"",.true,m~steps)
  do r over m~cpu~registerNames; v=m~cpu~register(r); t=t r"="v[1]"/"v[2]; end
  do f over m~cpu~flagNames; t=t f"="m~cpu~at(f); end
  t=t m~memory~peek(b,size)~c2x; steps=m~steps; refused=(m~fault\==.nil)
  undone=""; do while m~back; end; if m~memory~peek(b,size)\==first then undone="after" steps "steps back"
  return .array~of(t,undone,refused,steps)

::requires "AsmMachines.cls"

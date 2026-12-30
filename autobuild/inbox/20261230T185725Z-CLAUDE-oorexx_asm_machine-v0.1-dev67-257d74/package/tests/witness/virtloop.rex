/* virtloop.rex - the witness for virtual commands, stage 2: loops that a program writes out itself, on x86-64.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * Loops are made at random: moves, fills, counters that are stored, sums, and nine ways to end a loop.  Many of them the chip can prove
 * and snap, many it can not, some run out of the buffer and some read bytes that were never set.  Each program runs two times, with
 * virtcomm on and with virtcomm off.  Behind the loop, and again at the end, everything must be the same: every register with what is
 * known of it, every flag, every byte of both buffers, the refusal if there is one.  Then the run with virtcomm on is stepped back to
 * its beginning, and the buffers must be as they were.
 * Use:  rexx tests/witness/virtloop.rex COUNT SEED [show] */
parse arg count seed show .
if count="" then count=100; if seed="" then seed=1
call random 1,1,seed
differ=0; snapped=0; stepped=0; refused=0; endless=0; most=0; nl="0A"x
do k=1 to count
  t=program(); on=final(t,.true); off=final(t,.false)
  if off[4]="STEP_LIMIT" then do; endless=endless+1; iterate; end
  bad=""
  if on[1]\==off[1] then bad="behind the loop"; else if on[2]\==off[2] then bad="at the end"; else if on[3]\=="" then bad="stepped back:" on[3]
  if bad\=="" then do
    differ=differ+1; say "DIFFERS case" k "("bad")"; say t
    a=on[1]; b=off[1]; if a==b then do; a=on[2]; b=off[2]; end
    do j=1 to min(words(a),words(b)); if word(a,j)\==word(b,j) then say "  on :" word(a,j)~left(200)"   off:" word(b,j)~left(200); end
  end
  if on[4]="REFUSED" then refused=refused+1
  if on[5]<off[5] then do; snapped=snapped+1; if show\=="" then say "case" k": snapped," on[5] "steps for" off[5]; end; else stepped=stepped+1
  most=max(most,off[5]-on[5])
end
say count "loops at random, virtcomm on against virtcomm off:" differ "differ;" snapped "in fewer steps with virtcomm on," stepped "in the same number of steps,",
    endless "without an end (not compared);" refused "ended in a refusal, the same one; the longest took" most "steps fewer"
exit differ>0

program: procedure
  nl="0A"x
  t="section .data"nl"buf:"
  do 64; l=" db"; do j=1 to 16; l=l random(0,255)","; end; t=t||nl||l~strip("T",","); end
  t=t||nl"section .bss"nl"raw: resb 256"nl"section .text"nl"global _start"nl"_start:"nl
  turns=random(0,40); if random(1,5)=1 then turns=random(40,300)
  a=random(0,700); b=random(0,700); if random(1,6)=1 then b=a+random(-6,6); if b<0 then b=0
  from="buf+"a; if random(1,12)=1 then from="raw+"random(0,100); if random(1,12)=1 then from="rsp-"random(40,400); if random(1,25)=1 then from="buf+"random(1000,1023)
  t=t"  lea rsi, ["from"]"nl"  lea rdi, [buf+"||b"]"nl"  mov rdx," word("1 2 4 8 -1 -2 3 0",random(1,8)) nl"  mov rbx," random(0,9) nl
  if random(1,10)>1 then t=t"  mov rax, 0x1122334455667788"nl
  body=""; do random(0,5); body=body"  "one()||nl; end
  if random(1,2)=1 then do                     /* a move as people write it: load, store, both places move; up, down, and over each other */
    n=random(1,4); acc=word("al ax eax rax",n); size=word("1 2 4 8",n)
    p1="add rsi," size; if random(1,3)=1 then p1="sub rsi," size; if random(1,8)=1 then p1="nop"
    p2="add rdi," size; if random(1,3)=1 then p2="sub rdi," size; if random(1,8)=1 then p2="nop"
    if size=1 & random(1,2)=1 then do; p1=p1~changestr("add rsi, 1","inc rsi")~changestr("sub rsi, 1","dec rsi"); p2=p2~changestr("add rdi, 1","inc rdi")~changestr("sub rdi, 1","dec rdi"); end
    parts=.array~of("mov" acc", [rsi]","mov [rdi]," acc,p1,p2)
    if random(1,4)=1 then parts=.array~of(p1,"mov" acc", [rsi]",p2,"mov [rdi]," acc)
    body=""; do q over parts; body=body"  "q||nl; end
    a=random(300,700); b=a+random(-40,40)*size; if random(1,3)=1 then b=random(300,700)
    t=t"  lea rsi, [buf+"a"]"nl"  lea rdi, [buf+"||b"]"nl
  end
  /* the end of the loop: a counter in RCX, and a limit in R8 */
  e=random(1,12); c=turns; lim=0
  select
    when e=1 then tail="dec ecx|jnz .f"
    when e=2 then tail="dec rcx|jnz .f"
    when e=3 then tail="loop .f"
    when e=4 then do; s=random(1,3); c=turns*s; if random(1,6)=1 then c=c+1; tail="sub rcx," s"|jnz .f"; end
    when e=5 then do; s=random(1,3); c=turns*s; tail="sub rcx," s"|"word("ja jg jae jge jns",random(1,5)) ".f"; end
    when e=6 then do; c=random(0,5); lim=c+turns; tail="inc rcx|cmp rcx, r8|"word("jne jb jl jbe jle",random(1,5)) ".f"; end
    when e=7 then do; c=random(0,5); lim=c+turns; tail="add ecx, 2|cmp ecx," lim*2"|"word("jb jl jne",random(1,3)) ".f"; end
    when e=8 then tail="dec rcx|"word("jns jg jge",random(1,3)) ".f"
    when e=9 then tail="dec rcx|test rcx, rcx|"word("jnz jg ja",random(1,3)) ".f"
    when e=10 then do; c=random(0,5); lim=c+turns; tail="inc rcx|cmp r8, rcx|"word("ja jg jne jae",random(1,4)) ".f"; end
    when e=11 then do; c=turns//200; tail="dec cl|jnz .f"; end
    otherwise tail="add rcx, rdx|cmp rcx, 90|"word("jb jne jl",random(1,3)) ".f"; c=random(0,80)
  end
  t=t"  mov rcx," c nl"  mov r8," lim nl".f:"nl||body"  "tail~changestr("|",nl"  ")||nl"done: nop"nl"  mov eax, 60"nl"  xor edi, edi"nl"  syscall"nl
  return t

one: procedure                               /* one instruction of a loop: most of them can be proved, some can not */
  reg=word("rsi rdi",random(1,2)); n=random(1,4); acc=word("al ax eax rax",n); size=word("1 2 4 8",n); k=random(1,34)
  select
    when k<=5 then return "mov" acc", [rsi]"
    when k<=9 then return "mov [rdi]," acc
    when k=10 then return "mov [rdi]," word("cl cx ecx rcx",n)
    when k=11 then return "mov" word("byte word dword qword",n) "[rdi]," random(0,120)
    when k=12 then return "mov [rdi]," word("dl dx edx rdx",n)
    when k<=15 then return "inc" reg
    when k=16 then return "dec" reg
    when k<=19 then return "add" reg"," word("1 2 4 8",random(1,4))
    when k=20 then return "sub" reg"," word("1 2 4 8",random(1,4))
    when k=21 then return "add" reg", rdx"
    when k=22 then return "lea" reg", ["reg"+rdx*"word("1 2 4",random(1,3))"+"random(0,3)"]"
    when k=23 then return "movzx eax, byte [rsi]"
    when k=24 then return "mov" acc", [rsi+rbx]"
    when k=25 then return "mov [rdi+rbx*"word("1 2 4",random(1,3))"]," acc
    when k=26 then return "mov eax," random(0,255)
    when k=27 then return "xor eax, eax"
    when k=28 then return "mov rax, rdx"
    when k=29 then return "add rbx, rax"                 /* a sum: every turn needs the turn before */
    when k=30 then return "add al, [rsi]"
    when k=31 then return "cmp rsi, rdi"
    when k=32 then return "mov [rdi+rcx]," word("al dl",random(1,2))
    when k=33 then return "inc ebx"
    otherwise return "mov" acc", [rdi-"size"]"            /* reads what the turn before wrote */
  end

final: procedure
  use arg text,virt
  m=.AsmMachines~build("x86-64",text); m~virtcomm=virt
  b=m~program~symbols["buf"]; r=m~program~symbols["raw"]; first=m~memory~peek(b,1024)||m~memory~peek(r,256)
  stop=.directory~new; stop[m~program~symbols["done"]]=1
  how=m~run(60000,stop); behind=state(m,b,r)
  if how="BREAKPOINT" then how=m~run(60000)
  last=state(m,b,r); steps=m~steps
  undone=""; do while m~back; end
  if m~memory~peek(b,1024)||m~memory~peek(r,256)\==first then undone="the buffers are not as they were"
  return .array~of(behind,last,undone,how,steps)

state: procedure
  use arg m,b,r
  t=m~status
  if m~fault\==.nil then t=t m~fault~code"@"m~fault~address
  keys=m~cpu~stateKeys~sort
  do key over keys
    v=m~cpu~at(key); if \v~isA(.string) then v=v~class~id
    t=t key"="v~changestr(" ","_")
  end
  return t "BUF="m~memory~peek(b,1024)~c2x "RAW="m~memory~peek(r,256)~c2x "NOTES="m~notes~items

::requires "AsmMachines.cls"

; ga_core.asm -- rexxos_umi_ga dev2: the genetic algorithm engine, native x86-64 (NASM), scalar profile.
; Architecture: Tom Dyer.  Specification v0.1: ChatGPT.  Engine: Claude (Opus 5.5), 15-16 Dec 2026.
; Contract: docs/formats.md (dev1) and docs/formats-dev2.md.  No I/O, no globals, no OS: everything lives in the caller's ctx, input, arena and
; output.  SysV AMD64 calling convention on every exported symbol.  Baseline x86-64 only: no POPCNT; doubles use SSE2 scalar
; instructions (part of the x86-64 baseline) one IEEE operation at a time, never vectorised, never fused.
; Internal routines (prefixed i_) take rbx = engine state and may clobber caller-saved registers.
bits 64
default rel

global ga_run, ga_rng_seed, ga_rng_next, ga_rng_uniform, ga_rng_chance
global ga_onemax, ga_exchange, ga_cross_uniform, ga_mutate_bits, ga_required_arena
global ga_module_version, ga_unit, ga_cos2pi, ga_exp

; ---- ctx (C: struct ga_ctx) ----
%define CTX_IN        0
%define CTX_INLEN     8
%define CTX_ARENA     16
%define CTX_ARENALEN  24
%define CTX_OUT       32
%define CTX_OUTCAP    40
%define CTX_OUTLEN    48
%define CTX_JOB       56
%define CTX_JOBLEN    64
%define CTX_GENS      72
%define CTX_EVALS     80
%define CTX_REASON    88
%define CTX_DETAIL    92
%define CTX_TERM      96
%define CTX_FITNESS   100     ; built-in fitness id (docs/formats-dev2.md 1)

; ---- engine state, at arena+0 (4096 bytes) ----
%define S_RNG      0
%define S_P        32
%define S_L        40
%define S_W        48
%define S_G        56
%define S_LMASK    64
%define S_E        72
%define S_K        80
%define S_SEL      88
%define S_XM       96
%define S_MM       104
%define S_MR       112
%define S_XR       120
%define S_MAX      128
%define S_GLIM     136
%define S_ELIM     144
%define S_TARGET   152
%define S_POLICY   160
%define S_GEN      168
%define S_EVALS    176
%define S_NEXTID   184
%define S_ISLAND   192
%define S_OFLAGS   200
%define S_SINT     208
%define S_CUR      216
%define S_NXT      224
%define S_CURF     232
%define S_NXTF     240
%define S_CURID    248
%define S_NXTID    256
%define S_ORDER    264
%define S_OTMP     272
%define S_SCRATCH  280
%define S_CTX      288
%define S_SREC     296      ; first statistics record
%define S_SCOUNT   304
%define S_LASTSG   312      ; generation of the last statistics record
%define S_TERM     320
%define S_CFGOFF   328
%define S_POPOFF   336
%define S_POPLEN   344
%define S_HAVEPOP  352
%define S_NDIR     360
%define S_MAXOUT   368
%define S_BESTI    376
%define S_BEST     384
%define S_WORST    392
%define S_SUMLO    400
%define S_SUMHI    408
%define S_CFGLEN   416
%define S_VER      424      ; GA.CONFIG ProtocolVersion
%define S_GT       432      ; genome type
%define S_FT       440      ; fitness type
%define S_FID      448      ; built-in fitness id
%define S_LO       456
%define S_HI       464
%define S_STEP     472
%define S_REF      480      ; reference copy in the arena
%define S_REFLEN   488
%define S_REFOFF   496
%define S_HAVEREF  504
%define S_OPWORK   896      ; (after the 16 x 24 directory copy at 512)
%define S_CAP      904
%define S_SPAN     912      ; hi - lo, double
%define S_RSP      920      ; ga_run's stack, for a refusal from inside evaluation
%define S_ELEM     928      ; element genome (types 2-5)
%define S_DIR      512      ; private copy of the input directory entries (16 x 24)
%define S_CFG      1024     ; private copy of GA.CONFIG (256)
%define S_SIZE     4096

; ---- refusal reasons (docs/formats.md section 9) ----
%define R_PROTO    1
%define R_MISSING  2
%define R_CONFIG   3
%define R_GENOME   4
%define R_POPOVF   5
%define R_ARENA    6
%define R_CPU      7
%define R_MODULE   8
%define R_ABI      9
%define R_FITRES   11
%define R_BUDGET   17
%define R_DIR      18
%define R_OUTCAP   19
%define R_LATER    20
%define R_REF      21

%define MAXP       16777216
%define MAXL       16777216
%define MAXE       1048576  ; elements in a type 2-5 genome

section .rodata
align 8
ga_module_version: db "rexxos_umi_ga 0.1-dev2 ga_core scalar", 0
align 16
K_SIGN:     dq 0x8000000000000000, 0
K_ABS:      dq 0x7FFFFFFFFFFFFFFF, 0
K_TWO_PI:   dq 0x401921FB54442D18
K_QUARTER:  dq 0x3FD0000000000000
K_FOUR:     dq 0x4010000000000000
K_ONE:      dq 0x3FF0000000000000
K_TWO:      dq 0x4000000000000000
K_TEN:      dq 0x4024000000000000
K_TWENTY:   dq 0x4034000000000000
K_HUNDRED:  dq 0x4059000000000000
K_MTWENTY:  dq 0xC034000000000000
K_MPOINT2:  dq 0xBFC999999999999A
K_E:        dq 0x4005BF0A8B145769
K_LOG2E:    dq 0x3FF71547652B82FE
K_LN2HI:    dq 0x3FE62E42FEE00000
K_LN2LO:    dq 0x3DEA39EF35793C76
K_M708:     dq 0xC086200000000000
K_2M53:     dq 0x3CA0000000000000
K_LIM20:    dq 0x4130000000000000
COS_C:      dq 0xBFE0000000000000, 0x3FA5555555555555, 0xBF56C16C16C16C17, 0x3EFA01A01A01A01A
            dq 0xBE927E4FB7789F5C, 0x3E21EED8EFF8D898, 0xBDA93974A8C07C9D, 0x3D2AE7F3E733B81F
SIN_S:      dq 0xBFC5555555555555, 0x3F81111111111111, 0xBF2A01A01A01A01A, 0x3EC71DE3A556C734
            dq 0xBE5AE64567F544E4, 0x3DE6124613A86D09, 0xBD6AE7F3E733B81F, 0x3CE952C77030AD4A
EXP_E:      dq 0x3FF0000000000000, 0x3FE0000000000000, 0x3FC5555555555555, 0x3FA5555555555555
            dq 0x3F81111111111111, 0x3F56C16C16C16C17, 0x3F2A01A01A01A01A, 0x3EFA01A01A01A01A
            dq 0x3EC71DE3A556C734, 0x3E927E4FB7789F5C, 0x3E5AE64567F544E4, 0x3E21EED8EFF8D898
            dq 0x3DE6124613A86D09

section .text

; =====================================================================================================================
; Random numbers: splitmix64 seeding, xoshiro256** (Blackman and Vigna), bounded and Q31 draws.
; =====================================================================================================================

; void ga_rng_seed(uint64_t s[4], uint64_t seed)
ga_rng_seed:
    mov rax, rsi
    xor ecx, ecx
.next:
    mov r8, 0x9e3779b97f4a7c15
    add rax, r8
    mov rdx, rax
    mov r8, rdx
    shr r8, 30
    xor rdx, r8
    mov r8, 0xbf58476d1ce4e5b9
    imul rdx, r8
    mov r8, rdx
    shr r8, 27
    xor rdx, r8
    mov r8, 0x94d049bb133111eb
    imul rdx, r8
    mov r8, rdx
    shr r8, 31
    xor rdx, r8
    mov [rdi+rcx*8], rdx
    inc ecx
    cmp ecx, 4
    jb .next
    ret

; uint64_t ga_rng_next(uint64_t s[4])   -- clobbers rax, rcx, rdx, r8, r9, r10, r11
ga_rng_next:
    mov r8,  [rdi]          ; s0
    mov r9,  [rdi+8]        ; s1
    mov r10, [rdi+16]       ; s2
    mov r11, [rdi+24]       ; s3
    lea rax, [r9+r9*4]      ; s1*5
    rol rax, 7
    lea rax, [rax+rax*8]    ; *9
    mov rcx, r9
    shl rcx, 17             ; t
    xor r10, r8             ; s2 ^= s0
    xor r11, r9             ; s3 ^= s1
    xor r9, r10             ; s1 ^= s2
    xor r8, r11             ; s0 ^= s3
    xor r10, rcx            ; s2 ^= t
    rol r11, 45
    mov [rdi], r8
    mov [rdi+8], r9
    mov [rdi+16], r10
    mov [rdi+24], r11
    ret

; uint64_t ga_rng_uniform(uint64_t s[4], uint64_t n)   n > 0.  t = (2^64 - n) mod n; draw until r >= t; r mod n.
ga_rng_uniform:
    push rbx
    push r12
    push r13
    mov r12, rdi
    mov rbx, rsi
    mov rax, rbx
    neg rax
    xor edx, edx
    div rbx
    mov r13, rdx            ; threshold
.draw:
    mov rdi, r12
    call ga_rng_next
    cmp rax, r13
    jb .draw
    xor edx, edx
    div rbx
    mov rax, rdx
    pop r13
    pop r12
    pop rbx
    ret

; int ga_rng_chance(uint64_t s[4], uint32_t q31)   (next() >> 33) < q
ga_rng_chance:
    push rbx
    mov ebx, esi
    call ga_rng_next
    shr rax, 33
    cmp rax, rbx
    setb al
    movzx eax, al
    pop rbx
    ret

; =====================================================================================================================
; Packed binary genome operators.
; =====================================================================================================================

; int64_t ga_onemax(const uint64_t *g, uint64_t W)   SWAR population count (POPCNT is not baseline x86-64)
ga_onemax:
    xor eax, eax
    test rsi, rsi
    jz .done
    mov r9,  0x5555555555555555
    mov r10, 0x3333333333333333
    mov r11, 0x0f0f0f0f0f0f0f0f
.word:
    mov rdx, [rdi]
    mov rcx, rdx
    shr rcx, 1
    and rcx, r9
    sub rdx, rcx
    mov rcx, rdx
    shr rcx, 2
    and rdx, r10
    and rcx, r10
    add rdx, rcx
    mov rcx, rdx
    shr rcx, 4
    add rdx, rcx
    and rdx, r11
    mov rcx, 0x0101010101010101
    imul rdx, rcx
    shr rdx, 56
    add rax, rdx
    add rdi, 8
    dec rsi
    jnz .word
.done:
    ret

; mask of bit positions [lo, hi) within one word, 0 <= lo, hi <= 64.  in: rax = lo, rdx = hi.  out: rax.  clobbers rcx, r11
maskrange:
    cmp rdx, rax
    jbe .zero
    ; below(hi)
    mov r11, -1
    cmp rdx, 64
    jae .hi_all
    mov ecx, edx
    mov r11, 1
    shl r11, cl
    dec r11
.hi_all:
    cmp rax, 64
    jae .zero
    mov ecx, eax
    mov rax, 1
    shl rax, cl
    dec rax                 ; below(lo)
    not rax
    and rax, r11
    ret
.zero:
    xor eax, eax
    ret

; void ga_exchange(const uint64_t *a, const uint64_t *b, uint64_t *c1, uint64_t *c2, uint64_t W, uint64_t p, uint64_t q)
; bits [p, q) come from the other parent: c1 = a outside, b inside; c2 = b outside, a inside.
ga_exchange:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    mov r12, [rsp+56]       ; q (7th argument)
    mov rbx, rdi            ; a
    mov rbp, rsi            ; b
    mov r13, rdx            ; c1
    mov r14, rcx            ; c2
    mov r15, r9             ; p
    xor r10, r10            ; word index
    test r8, r8
    jz .out
.word:
    push r8
    push r10
    mov rsi, r10
    shl rsi, 6              ; base
    ; lo = clamp(p - base, 0, 64)
    xor eax, eax
    cmp r15, rsi
    jbe .lo_done
    mov rax, r15
    sub rax, rsi
    cmp rax, 64
    jbe .lo_done
    mov eax, 64
.lo_done:
    xor edx, edx
    cmp r12, rsi
    jbe .hi_done
    mov rdx, r12
    sub rdx, rsi
    cmp rdx, 64
    jbe .hi_done
    mov edx, 64
.hi_done:
    call maskrange          ; rax = m
    pop r10
    pop r8
    mov rcx, [rbx+r10*8]    ; a
    mov rdx, [rbp+r10*8]    ; b
    mov rsi, rcx
    xor rsi, rdx            ; a ^ b
    and rsi, rax            ; (a ^ b) & m
    xor rcx, rsi            ; c1 = a with b inside
    xor rdx, rsi            ; c2 = b with a inside
    mov [r13+r10*8], rcx
    mov [r14+r10*8], rdx
    inc r10
    cmp r10, r8
    jb .word
.out:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; void ga_cross_uniform(uint64_t s[4], const uint64_t *a, const uint64_t *b, uint64_t *c1, uint64_t *c2, uint64_t W,
;                       uint64_t lastmask)   per word m = next(); c1 = (a&m)|(b&~m); c2 = (b&m)|(a&~m); last word masked
ga_cross_uniform:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8
    mov rbx, rdi            ; rng
    mov rbp, rsi            ; a
    mov r12, rdx            ; b
    mov r13, rcx            ; c1
    mov r14, r8             ; c2
    mov r15, r9             ; W
    xor eax, eax
    mov [rsp], rax          ; word index
    test r15, r15
    jz .out
.word:
    mov rdi, rbx
    call ga_rng_next        ; m
    mov r10, [rsp]
    mov rcx, [rbp+r10*8]
    mov rdx, [r12+r10*8]
    mov rsi, rcx
    xor rsi, rdx            ; a ^ b
    mov rdi, rax
    not rdi
    and rsi, rdi            ; (a ^ b) & ~m
    xor rcx, rsi            ; c1: a where m, b elsewhere
    xor rdx, rsi            ; c2: b where m, a elsewhere
    lea r11, [r10+1]
    cmp r11, r15
    jne .store
    mov rdi, [rsp+64]       ; lastmask (7th argument)
    and rcx, rdi
    and rdx, rdi
.store:
    mov [r13+r10*8], rcx
    mov [r14+r10*8], rdx
    mov [rsp], r11
    cmp r11, r15
    jb .word
.out:
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; void ga_mutate_bits(uint64_t s[4], uint64_t *g, uint32_t q31, uint64_t L)   for bit i in 0..L-1: invert if chance(q)
ga_mutate_bits:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    mov rbx, rdi
    mov rbp, rsi
    mov r12d, edx
    mov r13, rcx
    xor r14, r14
    test r13, r13
    jz .out
.bit:
    mov rdi, rbx
    call ga_rng_next
    shr rax, 33
    cmp rax, r12
    jae .keep
    mov rcx, r14
    mov rdx, r14
    shr rdx, 6
    mov rax, 1
    shl rax, cl             ; cl = i mod 64 (shl masks the count)
    xor [rbp+rdx*8], rax
.keep:
    inc r14
    cmp r14, r13
    jb .bit
.out:
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; =====================================================================================================================
; Memory requirement (checked arithmetic): 4096 + 2*A(P*G) + 4*A(8P) + 2*A(4P) + A(G), A = round up to 64.
; uint64_t ga_required_arena(uint64_t P, uint64_t G)   returns ~0 on overflow.
; =====================================================================================================================
%macro A64 1
    add %1, 63
    jc .ovf
    and %1, -64
%endmacro
ga_required_arena:
    mov r8, rdi             ; P
    mov r9, rsi             ; G
    mov rax, r8
    mul r9
    jc .ovf
    A64 rax
    mov r10, rax
    add r10, rax            ; 2 * A(PG)
    jc .ovf
    mov rax, r8
    mov rcx, 8
    mul rcx
    jc .ovf
    A64 rax
    mov rcx, 4
    mul rcx
    jc .ovf
    add r10, rax
    jc .ovf
    mov rax, r8
    mov rcx, 4
    mul rcx
    jc .ovf
    A64 rax
    add rax, rax
    jc .ovf
    add r10, rax
    jc .ovf
    mov rax, r9
    A64 rax
    add r10, rax
    jc .ovf
    add r10, S_SIZE
    jc .ovf
    mov rax, r10
    ret
.ovf:
    mov rax, -1
    ret

; =====================================================================================================================
; dev2: doubles (unit draws, cos2pi, exp: docs/formats-dev2.md section 8), element-genome operators, generation,
; mutation and the built-in fitness functions.  Every double operation is one SSE2 scalar instruction, in the
; contract's order, with no fused multiply-add.  Internal routines take rbx = engine state.
; =====================================================================================================================

; double ga_unit(uint64_t s[4])   (next() >> 11) * 2^-53
ga_unit:
    call ga_rng_next
    shr rax, 11
    cvtsi2sd xmm0, rax
    mulsd xmm0, [K_2M53]
    ret

; double ga_cos2pi(double x)   cos(2 pi x), |x| <= 2^20, exact reduction by turns then quarter turns
ga_cos2pi:
    cvtsd2si rax, xmm0
    cvtsi2sd xmm1, rax          ; k
    subsd xmm0, xmm1            ; t = x - k        (exact)
    movapd xmm1, xmm0
    mulsd xmm1, [K_FOUR]        ; 4t               (exact)
    cvtsd2si rcx, xmm1          ; q
    cvtsi2sd xmm1, rcx
    mulsd xmm1, [K_QUARTER]     ; q * 0.25         (exact)
    subsd xmm0, xmm1            ; r                (exact)
    mulsd xmm0, [K_TWO_PI]      ; theta
    movapd xmm2, xmm0
    mulsd xmm2, xmm0            ; z = theta^2
    movsd xmm3, [COS_C+56]      ; C = c8
%assign k 6
%rep 7
    mulsd xmm3, xmm2
    addsd xmm3, [COS_C+k*8]
%assign k k-1
%endrep
    mulsd xmm3, xmm2
    addsd xmm3, [K_ONE]         ; C = 1 + C
    movsd xmm4, [SIN_S+56]      ; S = s8
%assign k 6
%rep 7
    mulsd xmm4, xmm2
    addsd xmm4, [SIN_S+k*8]
%assign k k-1
%endrep
    mulsd xmm4, xmm2
    mulsd xmm4, xmm0
    addsd xmm4, xmm0            ; S = theta + S
    and ecx, 3
    cmp ecx, 1
    je .q1
    cmp ecx, 2
    je .q2
    cmp ecx, 3
    je .q3
    movapd xmm0, xmm3           ; q = 0: C
    ret
.q1:
    movapd xmm0, xmm4           ; q = 1: -S
    xorpd xmm0, [K_SIGN]
    ret
.q2:
    movapd xmm0, xmm3           ; q = 2: -C
    xorpd xmm0, [K_SIGN]
    ret
.q3:
    movapd xmm0, xmm4           ; q = 3: S
    ret

; double ga_exp(double x)
ga_exp:
    ucomisd xmm0, [K_M708]
    jb .zero                    ; x < -708: +0
    movapd xmm1, xmm0
    mulsd xmm1, [K_LOG2E]
    cvtsd2si rax, xmm1          ; k
    cvtsi2sd xmm1, rax          ; (double) k
    movapd xmm2, xmm1
    mulsd xmm2, [K_LN2HI]
    subsd xmm0, xmm2            ; r = x - k*LN2_HI
    mulsd xmm1, [K_LN2LO]
    subsd xmm0, xmm1            ; r = r - k*LN2_LO
    movsd xmm3, [EXP_E+96]      ; p = e13
%assign j 11
%rep 12
    mulsd xmm3, xmm0
    addsd xmm3, [EXP_E+j*8]
%assign j j-1
%endrep
    mulsd xmm3, xmm0
    addsd xmm3, [K_ONE]         ; p = p*r + 1
    add rax, 1023
    shl rax, 52
    movq xmm1, rax              ; 2^k
    mulsd xmm3, xmm1
    movapd xmm0, xmm3
    ret
.zero:
    xorpd xmm0, xmm0
    ret

; ---- clamps to the job's bounds ----
%macro FCLAMP 1                 ; xmm register: below lo -> lo, above hi -> hi
    ucomisd %1, [rbx+S_LO]
    jae %%nlo
    movsd %1, [rbx+S_LO]
%%nlo:
    ucomisd %1, [rbx+S_HI]
    jbe %%nhi
    movsd %1, [rbx+S_HI]
%%nhi:
%endmacro
%macro ICLAMP 1                 ; GP register, signed
    cmp %1, [rbx+S_LO]
    jge %%nlo
    mov %1, [rbx+S_LO]
%%nlo:
    cmp %1, [rbx+S_HI]
    jle %%nhi
    mov %1, [rbx+S_HI]
%%nhi:
%endmacro

; ---------------------------------------------------------------------------------------------------------------------
; element crossovers: rdi a, rsi b, rdx c1, rcx c2 (and r8 p, r9 q where they take cut points)
; ---------------------------------------------------------------------------------------------------------------------
e_exchange:                     ; elements [p, q) from the other parent
    xor r10, r10
.l:
    cmp r10, [rbx+S_L]
    jae .d
    mov rax, [rdi+r10*8]
    mov r11, [rsi+r10*8]
    cmp r10, r8
    jb .put
    cmp r10, r9
    jae .put
    xchg rax, r11
.put:
    mov [rdx+r10*8], rax
    mov [rcx+r10*8], r11
    inc r10
    jmp .l
.d:
    ret

e_uniform:                      ; per element r = next(): bit 63 set -> c1 a, c2 b; clear -> c1 b, c2 a
    push r12
    push r13
    push r14
    push r15
    push rbp
    mov r12, rdi
    mov r13, rsi
    mov r14, rdx
    mov r15, rcx
    xor ebp, ebp
.l:
    cmp rbp, [rbx+S_L]
    jae .d
    lea rdi, [rbx+S_RNG]
    call ga_rng_next
    mov rcx, [r12+rbp*8]
    mov rdx, [r13+rbp*8]
    bt rax, 63
    jc .put
    xchg rcx, rdx
.put:
    mov [r14+rbp*8], rcx
    mov [r15+rbp*8], rdx
    inc rbp
    jmp .l
.d:
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    ret

e_arith:                        ; integers: c1 = floor((a+b)/2), c2 = (a+b) - c1.  doubles: blend with alpha = unit()
    cmp qword [rbx+S_GT], 4
    je .flt
    xor r10, r10
.il:
    cmp r10, [rbx+S_L]
    jae .id
    mov rax, [rdi+r10*8]
    add rax, [rsi+r10*8]        ; a + b (|a|, |b| < 2^62: no overflow)
    mov r8, rax
    sar r8, 1                   ; floor
    sub rax, r8
    mov [rdx+r10*8], r8
    mov [rcx+r10*8], rax
    inc r10
    jmp .il
.id:
    ret
.flt:
    push r12
    push r13
    push r14
    push r15
    push rbp
    sub rsp, 16
    mov r12, rdi
    mov r13, rsi
    mov r14, rdx
    mov r15, rcx
    lea rdi, [rbx+S_RNG]
    call ga_unit
    movsd [rsp], xmm0           ; alpha
    xor ebp, ebp
.fl:
    cmp rbp, [rbx+S_L]
    jae .fd
    movsd xmm1, [r12+rbp*8]     ; a
    movsd xmm2, [r13+rbp*8]     ; b
    movapd xmm3, xmm2
    subsd xmm3, xmm1            ; d = b - a
    mulsd xmm3, [rsp]           ; alpha * d
    addsd xmm3, xmm1            ; c1 = a + alpha*d
    FCLAMP xmm3
    movsd [r14+rbp*8], xmm3
    movapd xmm4, xmm1
    subsd xmm4, xmm2            ; e = a - b
    mulsd xmm4, [rsp]           ; alpha * e
    addsd xmm4, xmm2            ; c2 = b + alpha*e
    FCLAMP xmm4
    movsd [r15+rbp*8], xmm4
    inc rbp
    jmp .fl
.fd:
    add rsp, 16
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    ret

ox_one:                         ; rdi keep, rsi fill, rdx out, r8 p, r9 q: OX1 child (docs/formats-dev2.md 7)
    push r12
    push r13
    push r14
    push r15
    push rbp
    mov r12, rdi
    mov r13, rsi
    mov r14, rdx
    mov r15, [rbx+S_L]
    mov rdi, [rbx+S_OPWORK]
    mov rcx, r15
    add rcx, 63
    shr rcx, 6
    xor eax, eax
    rep stosq                   ; membership bitmap cleared
    mov rbp, [rbx+S_OPWORK]
    mov r10, r8
.seg:
    cmp r10, r9
    jae .fill
    mov rax, [r12+r10*8]
    mov [r14+r10*8], rax
    bts [rbp], rax
    inc r10
    jmp .seg
.fill:
    mov rcx, r15
    sub rcx, r9
    add rcx, r8                 ; positions to fill: L - (q - p)
    mov r10, r9                 ; position, from q
    mov r11, r9                 ; index into fill, from q
.f:
    test rcx, rcx
    jz .d
.nj:
    cmp r11, r15
    jb .jok
    xor r11d, r11d
.jok:
    mov rax, [r13+r11*8]
    inc r11
    bt [rbp], rax
    jc .nj
    bts [rbp], rax
    cmp r10, r15
    jb .pok
    xor r10d, r10d
.pok:
    mov [r14+r10*8], rax
    inc r10
    dec rcx
    jmp .f
.d:
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    ret

e_ox:                           ; rdi a, rsi b, rdx c1, rcx c2, r8 p, r9 q
    push r12
    push r13
    push r14
    push r15
    push rbp
    push rcx
    mov r12, rdi
    mov r13, rsi
    mov r14, r8
    mov r15, r9
    call ox_one                 ; child 1: keep a, fill from b
    pop rdx                     ; c2
    mov rdi, r13
    mov rsi, r12
    mov r8, r14
    mov r9, r15
    call ox_one                 ; child 2: keep b, fill from a
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    ret

; ---------------------------------------------------------------------------------------------------------------------
; i_mutate: rdi = genome, by MutationMethod
; ---------------------------------------------------------------------------------------------------------------------
i_mutate:
    mov rax, [rbx+S_MM]
    cmp rax, 2
    je m_int_replace
    cmp rax, 3
    je m_int_perturb
    cmp rax, 4
    je m_f_perturb
    cmp rax, 5
    je m_swap
    cmp rax, 6
    je m_inversion
    mov rsi, rdi                ; 1: bit inversion (dev1)
    lea rdi, [rbx+S_RNG]
    mov edx, [rbx+S_MR]
    mov rcx, [rbx+S_L]
    jmp ga_mutate_bits

%macro MUT_PROLOGUE 0
    push r12
    push r13
    push rbp
    mov r12, rdi
    xor ebp, ebp
%endmacro
%macro MUT_EPILOGUE 0
    pop rbp
    pop r13
    pop r12
    ret
%endmacro
%macro CHANCE_OR 1              ; draw chance(MutationRate); jump to %1 when it misses
    lea rdi, [rbx+S_RNG]
    mov esi, [rbx+S_MR]
    call ga_rng_chance
    test eax, eax
    jz %1
%endmacro

m_int_replace:
    MUT_PROLOGUE
.l:
    cmp rbp, [rbx+S_L]
    jae .d
    CHANCE_OR .n
    lea rdi, [rbx+S_RNG]
    mov rsi, [rbx+S_HI]
    sub rsi, [rbx+S_LO]
    inc rsi                     ; hi - lo + 1
    call ga_rng_uniform
    add rax, [rbx+S_LO]
    mov [r12+rbp*8], rax
.n:
    inc rbp
    jmp .l
.d:
    MUT_EPILOGUE

m_int_perturb:
    MUT_PROLOGUE
.l:
    cmp rbp, [rbx+S_L]
    jae .d
    CHANCE_OR .n
    lea rdi, [rbx+S_RNG]
    mov rsi, [rbx+S_STEP]
    lea rsi, [rsi+rsi+1]        ; 2 step + 1
    call ga_rng_uniform
    mov rcx, [r12+rbp*8]
    add rcx, rax
    sub rcx, [rbx+S_STEP]
    ICLAMP rcx
    mov [r12+rbp*8], rcx
.n:
    inc rbp
    jmp .l
.d:
    MUT_EPILOGUE

m_f_perturb:
    MUT_PROLOGUE
.l:
    cmp rbp, [rbx+S_L]
    jae .d
    CHANCE_OR .n
    lea rdi, [rbx+S_RNG]
    call ga_unit                ; u
    mulsd xmm0, [K_TWO]         ; t = u * 2
    subsd xmm0, [K_ONE]         ; t = t - 1
    mulsd xmm0, [rbx+S_STEP]    ; t = t * step
    movsd xmm1, [r12+rbp*8]
    addsd xmm1, xmm0            ; x = x + t
    FCLAMP xmm1
    movsd [r12+rbp*8], xmm1
.n:
    inc rbp
    jmp .l
.d:
    MUT_EPILOGUE

m_swap:
    MUT_PROLOGUE
.l:
    cmp rbp, [rbx+S_L]
    jae .d
    CHANCE_OR .n
    lea rdi, [rbx+S_RNG]
    mov rsi, [rbx+S_L]
    call ga_rng_uniform         ; j
    mov rcx, [r12+rbp*8]
    mov rdx, [r12+rax*8]
    mov [r12+rbp*8], rdx
    mov [r12+rax*8], rcx
.n:
    inc rbp
    jmp .l
.d:
    MUT_EPILOGUE

m_inversion:                    ; once per child
    MUT_PROLOGUE
    CHANCE_OR .d
    lea rdi, [rbx+S_RNG]
    mov rsi, [rbx+S_L]
    call ga_rng_uniform
    mov r13, rax                ; p
    lea rdi, [rbx+S_RNG]
    mov rsi, [rbx+S_L]
    call ga_rng_uniform         ; q
    cmp r13, rax
    jbe .rev
    xchg r13, rax
.rev:
    cmp r13, rax
    jae .d
    mov rcx, [r12+r13*8]
    mov rdx, [r12+rax*8]
    mov [r12+r13*8], rdx
    mov [r12+rax*8], rcx
    inc r13
    dec rax
    jmp .rev
.d:
    MUT_EPILOGUE

; ---------------------------------------------------------------------------------------------------------------------
; i_init_candidate: rdi = genome, generation 0 by genome type
; ---------------------------------------------------------------------------------------------------------------------
i_init_candidate:
    push r12
    push r13
    push rbp
    mov r12, rdi
    xor ebp, ebp
    mov rax, [rbx+S_GT]
    cmp rax, 1
    je .bin
    cmp rax, 4
    je .flt
    cmp rax, 5
    je .perm
.int:
    cmp rbp, [rbx+S_L]
    jae .d
    lea rdi, [rbx+S_RNG]
    mov rsi, [rbx+S_HI]
    sub rsi, [rbx+S_LO]
    inc rsi
    call ga_rng_uniform
    add rax, [rbx+S_LO]
    mov [r12+rbp*8], rax
    inc rbp
    jmp .int
.flt:
    cmp rbp, [rbx+S_L]
    jae .d
    lea rdi, [rbx+S_RNG]
    call ga_unit
    mulsd xmm0, [rbx+S_SPAN]    ; x = u * (hi - lo)
    addsd xmm0, [rbx+S_LO]      ; x = lo + x
    FCLAMP xmm0
    movsd [r12+rbp*8], xmm0
    inc rbp
    jmp .flt
.bin:
    cmp rbp, [rbx+S_W]
    jae .binmask
    lea rdi, [rbx+S_RNG]
    call ga_rng_next
    mov [r12+rbp*8], rax
    inc rbp
    jmp .bin
.binmask:
    mov rax, [rbx+S_LMASK]
    and [r12+rbp*8-8], rax
    jmp .d
.perm:
    cmp rbp, [rbx+S_L]
    jae .fy
    mov [r12+rbp*8], rbp
    inc rbp
    jmp .perm
.fy:
    mov r13, [rbx+S_L]
    dec r13                     ; i = L - 1 down to 1
.fyl:
    test r13, r13
    jz .d
    lea rdi, [rbx+S_RNG]
    lea rsi, [r13+1]
    call ga_rng_uniform         ; j
    mov rcx, [r12+r13*8]
    mov rdx, [r12+rax*8]
    mov [r12+r13*8], rdx
    mov [r12+rax*8], rcx
    dec r13
    jmp .fyl
.d:
    pop rbp
    pop r13
    pop r12
    ret

; ---------------------------------------------------------------------------------------------------------------------
; i_fitness: rdi = genome -> rax (i64, or double bits)
; ---------------------------------------------------------------------------------------------------------------------
i_fitness:
    mov rax, [rbx+S_FID]
    cmp rax, 1
    je .sphere
    cmp rax, 2
    je f_rosenbrock
    cmp rax, 3
    je f_rastrigin
    cmp rax, 4
    je f_ackley
    cmp rax, 5
    je f_tsp
    cmp rax, 6
    je f_knapsack
    mov rsi, [rbx+S_W]          ; 0: OneMax
    jmp ga_onemax
.sphere:
    cmp qword [rbx+S_GT], 4
    je f_sphere_f
    xor eax, eax                ; integer sphere
    xor ecx, ecx
.si:
    cmp rcx, [rbx+S_L]
    jae .sd
    mov rdx, [rdi+rcx*8]
    imul rdx, rdx
    add rax, rdx
    inc rcx
    jmp .si
.sd:
    ret

f_sphere_f:
    xorpd xmm0, xmm0
    xor ecx, ecx
.l:
    cmp rcx, [rbx+S_L]
    jae .d
    movsd xmm1, [rdi+rcx*8]
    mulsd xmm1, xmm1
    addsd xmm0, xmm1
    inc rcx
    jmp .l
.d:
    movq rax, xmm0
    ret

f_rosenbrock:
    xorpd xmm0, xmm0            ; s
    xor ecx, ecx
    mov rdx, [rbx+S_L]
    dec rdx
.l:
    cmp rcx, rdx
    jae .d
    movsd xmm1, [rdi+rcx*8]     ; x[i]
    movapd xmm2, xmm1
    mulsd xmm2, xmm1            ; x[i]*x[i]
    movsd xmm3, [rdi+rcx*8+8]
    subsd xmm3, xmm2            ; a = x[i+1] - x[i]^2
    mulsd xmm3, xmm3            ; a = a*a
    mulsd xmm3, [K_HUNDRED]     ; a = 100*a
    movsd xmm4, [K_ONE]
    subsd xmm4, xmm1            ; b = 1 - x[i]
    mulsd xmm4, xmm4            ; b = b*b
    addsd xmm3, xmm4            ; a = a + b
    addsd xmm0, xmm3            ; s = s + a
    inc rcx
    jmp .l
.d:
    movq rax, xmm0
    ret

f_rastrigin:
    push r12
    push r13
    sub rsp, 24
    mov r12, rdi
    mov rax, [rbx+S_L]
    cvtsi2sd xmm0, rax
    mulsd xmm0, [K_TEN]         ; s = 10 * L
    movsd [rsp], xmm0
    xor r13d, r13d
.l:
    cmp r13, [rbx+S_L]
    jae .d
    movsd xmm0, [r12+r13*8]
    call ga_cos2pi              ; c
    mulsd xmm0, [K_TEN]         ; c = 10 * c
    movsd xmm1, [r12+r13*8]
    mulsd xmm1, xmm1            ; t = x*x
    subsd xmm1, xmm0            ; t = t - c
    movsd xmm2, [rsp]
    addsd xmm2, xmm1            ; s = s + t
    movsd [rsp], xmm2
    inc r13
    jmp .l
.d:
    mov rax, [rsp]
    add rsp, 24
    pop r13
    pop r12
    ret

f_ackley:
    push r12
    push r13
    sub rsp, 40                 ; [rsp] s1, [rsp+8] s2, [rsp+16] t1
    mov r12, rdi
    xor eax, eax
    mov [rsp], rax
    mov [rsp+8], rax
    xor r13d, r13d
.l:
    cmp r13, [rbx+S_L]
    jae .d
    movsd xmm1, [r12+r13*8]
    mulsd xmm1, xmm1
    movsd xmm2, [rsp]
    addsd xmm2, xmm1            ; s1 = s1 + x*x
    movsd [rsp], xmm2
    movsd xmm0, [r12+r13*8]
    call ga_cos2pi
    movsd xmm2, [rsp+8]
    addsd xmm2, xmm0            ; s2 = s2 + cos2pi(x)
    movsd [rsp+8], xmm2
    inc r13
    jmp .l
.d:
    mov rax, [rbx+S_L]
    cvtsi2sd xmm1, rax          ; n
    movsd xmm0, [rsp]
    divsd xmm0, xmm1            ; s1 / n
    sqrtsd xmm0, xmm0
    mulsd xmm0, [K_MPOINT2]     ; t1 = -0.2 * t1
    call ga_exp
    mulsd xmm0, [K_MTWENTY]     ; t1 = -20 * t1
    movsd [rsp+16], xmm0
    mov rax, [rbx+S_L]
    cvtsi2sd xmm1, rax
    movsd xmm0, [rsp+8]
    divsd xmm0, xmm1            ; s2 / n
    call ga_exp                 ; t2
    movsd xmm1, [rsp+16]
    subsd xmm1, xmm0            ; f = t1 - t2
    addsd xmm1, [K_TWENTY]      ; f = f + 20
    addsd xmm1, [K_E]           ; f = f + E
    movq rax, xmm1
    add rsp, 40
    pop r13
    pop r12
    ret

f_tsp:                          ; closed tour over the distance matrix in the reference copy
    mov r8, [rbx+S_REF]
    add r8, 32
    mov r9, [rbx+S_L]
    xor eax, eax
    xor ecx, ecx
.l:
    cmp rcx, r9
    jae .d
    mov rdx, [rdi+rcx*8]        ; from
    lea r10, [rcx+1]
    cmp r10, r9
    jb .ok
    xor r10d, r10d
.ok:
    mov r10, [rdi+r10*8]        ; to
    mov r11, rdx
    imul r11, r9
    add r11, r10
    add rax, [r8+r11*8]
    inc rcx
    jmp .l
.d:
    ret

f_knapsack:                     ; set bits in order: total weight and value; infeasible -> capacity - weight
    mov r8, [rbx+S_REF]
    add r8, 32                  ; weights
    mov r9, [rbx+S_L]
    lea r9, [r8+r9*8]           ; values
    xor r10d, r10d              ; weight
    xor r11d, r11d              ; value
    xor esi, esi                ; word
.w:
    cmp rsi, [rbx+S_W]
    jae .t
    mov rdx, [rdi+rsi*8]
.b:
    test rdx, rdx
    jz .nw
    bsf rcx, rdx
    btr rdx, rcx
    mov rax, rsi
    shl rax, 6
    add rax, rcx                ; bit index
    add r10, [r8+rax*8]
    add r11, [r9+rax*8]
    jmp .b
.nw:
    inc rsi
    jmp .w
.t:
    cmp r10, [rbx+S_CAP]
    jg .inf
    mov rax, r11
    ret
.inf:
    mov rax, [rbx+S_CAP]
    sub rax, r10
    ret

; =====================================================================================================================
; ga_run
; int ga_run(struct ga_ctx *ctx)   0: completed; otherwise the refusal reason (also in ctx, with its detail).
; =====================================================================================================================
%macro REFUSE 2
    mov eax, %1
    mov edx, %2
    jmp refuse
%endmacro

ga_run:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8
    mov r15, rdi
    xor eax, eax
    mov [r15+CTX_OUTLEN], rax
    mov [r15+CTX_GENS], rax
    mov [r15+CTX_EVALS], rax
    mov [r15+CTX_REASON], eax
    mov [r15+CTX_DETAIL], eax
    mov [r15+CTX_TERM], eax
    mov rbx, [r15+CTX_ARENA]
    test rbx, rbx
    jz .no_arena
    test rbx, 63
    jnz .no_arena
    cmp qword [r15+CTX_ARENALEN], S_SIZE
    jb .no_arena
    mov rdi, rbx
    xor eax, eax
    mov ecx, S_SIZE/8
    rep stosq
    mov [rbx+S_CTX], r15
    mov [rbx+S_RSP], rsp
    mov eax, [r15+CTX_FITNESS]
    mov [rbx+S_FID], rax
    call i_directory
    test eax, eax
    jnz refuse
    call i_config
    test eax, eax
    jnz refuse
    call i_fitness_compat
    test eax, eax
    jnz refuse
    call i_reference_header
    test eax, eax
    jnz refuse
    call i_population_header
    test eax, eax
    jnz refuse
    call i_layout
    test eax, eax
    jnz refuse
    call i_reference_load
    test eax, eax
    jnz refuse
    lea rdi, [rbx+S_RNG]
    mov rsi, [rbx+S_CFG+0x90]
    call ga_rng_seed
    call i_population_load
    test eax, eax
    jnz refuse
    ; ---- no refusal past this point ----
    call i_execute
    mov r15, [rbx+S_CTX]
    xor eax, eax
    jmp ga_return
.no_arena:
    REFUSE R_ARENA, 0

refuse:                         ; eax = reason, edx = detail; r15 = ctx.  Clears the output.
    mov [r15+CTX_REASON], eax
    mov [r15+CTX_DETAIL], edx
    mov r12d, eax
    mov rdi, [r15+CTX_OUT]
    mov rcx, [r15+CTX_OUTCAP]
    test rdi, rdi
    jz .cleared
    xor eax, eax
    rep stosb
.cleared:
    xor eax, eax
    mov [r15+CTX_OUTLEN], rax
    mov eax, r12d
ga_return:
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ---------------------------------------------------------------------------------------------------------------------
; i_directory: validate the input slot directory; copy its entries to S_DIR.  -> eax reason, edx detail
; ---------------------------------------------------------------------------------------------------------------------
i_directory:
    mov r15, [rbx+S_CTX]
    mov r12, [r15+CTX_IN]
    mov r13, [r15+CTX_INLEN]
    cmp r13, 16
    jb .bad0
    cmp dword [r12], 'GADR'
    jne .bad0
    cmp word [r12+4], 1
    jne .bad4
    movzx r14d, word [r12+6]    ; n
    test r14, r14
    jz .bad6
    cmp r14, 16
    ja .bad6
    imul rbp, r14, 24
    add rbp, 16                 ; dirlen
    cmp rbp, r13
    ja .bad6
    cmp [r12+8], r13
    jne .bad8
    ; copy the entries once
    lea rsi, [r12+16]
    lea rdi, [rbx+S_DIR]
    imul rcx, r14, 24
    rep movsb
    mov [rbx+S_NDIR], r14
    ; per entry
    xor r8, r8                  ; j
    xor r9, r9                  ; seen mask
.entry:
    imul r10, r8, 24
    lea r11, [rbx+S_DIR+r10]    ; entry
    lea edx, [r10+16]           ; detail = entry offset
    cmp dword [r11+4], 0
    jne .bad_e
    mov eax, [r11]
    test eax, eax
    jz .bad_e
    cmp eax, 7
    ja .bad_e
    bt r9, rax
    jc .bad_e
    bts r9, rax
    mov rax, [r11+8]            ; off
    test rax, 7
    jnz .bad_e
    cmp rax, rbp
    jb .bad_e
    mov rcx, [r11+16]           ; len
    test rcx, rcx
    jz .bad_e
    add rcx, rax
    jc .bad_e
    cmp rcx, r13
    ja .bad_e
    ; overlap with earlier entries
    xor rsi, rsi
.prior:
    cmp rsi, r8
    jae .prior_ok
    imul rdi, rsi, 24
    lea rdi, [rbx+S_DIR+rdi]
    ; disjoint iff end_a <= off_b or end_b <= off_a
    mov rax, [r11+8]
    add rax, [r11+16]           ; end of this
    cmp rax, [rdi+8]
    jbe .disjoint
    mov rax, [rdi+8]
    add rax, [rdi+16]           ; end of earlier
    cmp rax, [r11+8]
    jbe .disjoint
    jmp .bad_e
.disjoint:
    inc rsi
    jmp .prior
.prior_ok:
    inc r8
    cmp r8, r14
    jb .entry
    ; later-release slots, in entry order
    xor r8, r8
.later:
    imul r10, r8, 24
    mov eax, [rbx+S_DIR+r10]
    cmp eax, 3
    jb .later_next
    cmp eax, 4                  ; GA.REFERENCE: supported from dev2
    je .later_next
    mov edx, eax
    mov eax, R_LATER
    ret
.later_next:
    inc r8
    cmp r8, r14
    jb .later
    ; CONFIG required; POPULATION optional
    xor r8, r8
    xor eax, eax
    mov [rbx+S_CFGOFF], rax
.find:
    imul r10, r8, 24
    lea r11, [rbx+S_DIR+r10]
    mov eax, [r11]
    cmp eax, 1
    jne .not_cfg
    mov rax, [r11+8]
    mov [rbx+S_CFGOFF], rax
    mov rax, [r11+16]
    mov [rbx+S_CFGLEN], rax
    jmp .next_slot
.not_cfg:
    cmp eax, 2
    jne .not_pop
    mov rax, [r11+8]
    mov [rbx+S_POPOFF], rax
    mov rax, [r11+16]
    mov [rbx+S_POPLEN], rax
    mov qword [rbx+S_HAVEPOP], 1
    jmp .next_slot
.not_pop:
    cmp eax, 4
    jne .next_slot
    mov rax, [r11+8]
    mov [rbx+S_REFOFF], rax
    mov rax, [r11+16]
    mov [rbx+S_REFLEN], rax
    mov qword [rbx+S_HAVEREF], 1
.next_slot:
    inc r8
    cmp r8, r14
    jb .find
    bt r9, 1
    jnc .missing
    xor eax, eax
    ret
.missing:
    mov eax, R_MISSING
    mov edx, 1
    ret
.bad0:
    mov eax, R_DIR
    xor edx, edx
    ret
.bad4:
    mov eax, R_DIR
    mov edx, 4
    ret
.bad6:
    mov eax, R_DIR
    mov edx, 6
    ret
.bad8:
    mov eax, R_DIR
    mov edx, 8
    ret
.bad_e:
    mov eax, R_DIR
    ret

; ---------------------------------------------------------------------------------------------------------------------
; i_config: validate GA.CONFIG (copied once to S_CFG), in the contract's order; store the engine parameters.
; ---------------------------------------------------------------------------------------------------------------------
%macro CFAIL 2
    mov eax, %1
    mov edx, %2
    ret
%endmacro
i_config:
    mov r15, [rbx+S_CTX]
    mov r12, [r15+CTX_IN]
    add r12, [rbx+S_CFGOFF]     ; config in the input
    mov r13, [rbx+S_CFGLEN]     ; its slot length
    cmp r13, 8
    jb .c0
    cmp dword [r12], 'GACF'
    jne .c0
    movzx eax, word [r12+4]
    cmp eax, 1
    jb .proto
    cmp eax, 2
    ja .proto
    mov [rbx+S_VER], rax
    cmp word [r12+6], 256
    jne .c6
    cmp r13, 256
    jne .c6
    mov rsi, r12
    lea rdi, [rbx+S_CFG]
    mov ecx, 256
    rep movsb
    lea r12, [rbx+S_CFG]        ; from here on: the private copy only
    ; 0x10 job identity = envelope job, NUL padded
    mov rsi, [r15+CTX_JOB]
    mov rcx, [r15+CTX_JOBLEN]
    test rcx, rcx
    jz .c10
    cmp rcx, 64
    ja .c10
    xor r8, r8
.job:
    movzx eax, byte [rsi+r8]
    cmp al, 33
    jb .c10
    cmp al, 126
    ja .c10
    cmp al, [r12+0x10+r8]
    jne .c10
    inc r8
    cmp r8, rcx
    jb .job
.pad:
    cmp r8, 64
    jae .job_ok
    cmp byte [r12+0x10+r8], 0
    jne .c10
    inc r8
    jmp .pad
.job_ok:
    ; 0x50 P
    mov eax, [r12+0x50]
    cmp eax, 2
    jb .c50
    cmp eax, MAXP
    ja .ovf50
    mov [rbx+S_P], rax
    ; 0x54 genome type: v1 as dev1; v2 accepts 1-5
    mov eax, [r12+0x54]
    cmp qword [rbx+S_VER], 1
    jne .gt2
    cmp eax, 1
    je .gt_ok
    cmp eax, 2
    jb .g54
    cmp eax, 5
    ja .g54
    CFAIL R_LATER, 0x54
.gt2:
    test eax, eax
    jz .g54
    cmp eax, 5
    ja .g54
.gt_ok:
    mov [rbx+S_GT], rax
    xor ecx, ecx
    cmp eax, 1
    setne cl
    mov [rbx+S_ELEM], rcx
    ; 0x58 L: binary 1..2^24, elements 1..2^20, permutations from 2
    mov eax, [r12+0x58]
    test eax, eax
    jz .c58
    mov ecx, MAXL
    cmp qword [rbx+S_GT], 1
    je .lmax
    mov ecx, MAXE
.lmax:
    cmp eax, ecx
    ja .c58
    cmp qword [rbx+S_GT], 5
    jne .lok
    cmp eax, 2
    jb .c58
.lok:
    mov [rbx+S_L], rax
    ; 0x5C objective count
    mov eax, [r12+0x5C]
    cmp eax, 1
    je .oc_ok
    test eax, eax
    jz .c5c
    cmp eax, 32
    ja .c5c
    CFAIL R_LATER, 0x5C
.oc_ok:
    ; 0x60 direction: bits >= count zero
    mov eax, [r12+0x60]
    test eax, ~1
    jnz .c60
    mov [rbx+S_MAX], rax
    ; 0x64 selection
    mov eax, [r12+0x64]
    test eax, eax
    jz .c64
    cmp eax, 3
    ja .c64
    mov [rbx+S_SEL], rax
    ; 0x68 tournament size
    mov ecx, [r12+0x68]
    cmp eax, 1
    jne .k_zero
    cmp ecx, 2
    jb .c68
    cmp ecx, 64
    ja .c68
    cmp rcx, [rbx+S_P]
    ja .c68
    mov [rbx+S_K], rcx
    jmp .k_ok
.k_zero:
    test ecx, ecx
    jnz .c68
.k_ok:
    ; 0x6C crossover: 1-5, compatible with the genome type, single-point needs L >= 2
    mov eax, [r12+0x6C]
    test eax, eax
    jz .c6c
    cmp eax, 5
    ja .c6c
    mov rcx, [rbx+S_GT]
    mov edx, 0x0E               ; binary: 1, 2, 3
    cmp ecx, 1
    je .xmask
    mov edx, 0x20               ; permutation: 5
    cmp ecx, 5
    je .xmask
    mov edx, 0x1E               ; numeric: 1, 2, 3, 4
.xmask:
    bt edx, eax
    jnc .c6c
    cmp eax, 1
    jne .xm_ok
    cmp qword [rbx+S_L], 2
    jb .c6c
.xm_ok:
    mov [rbx+S_XM], rax
    ; 0x70 mutation: 1-6, compatible with the genome type
    mov eax, [r12+0x70]
    test eax, eax
    jz .c70
    cmp eax, 6
    ja .c70
    mov rcx, [rbx+S_GT]
    mov edx, 0x02               ; binary: 1
    cmp ecx, 1
    je .mmask
    mov edx, 0x10               ; double: 4
    cmp ecx, 4
    je .mmask
    mov edx, 0x60               ; permutation: 5, 6
    cmp ecx, 5
    je .mmask
    mov edx, 0x0C               ; integer: 2, 3
.mmask:
    bt edx, eax
    jnc .c70
    mov [rbx+S_MM], rax
    ; 0x74 elites
    mov eax, [r12+0x74]
    cmp rax, [rbx+S_P]
    jae .c74
    mov [rbx+S_E], rax
    ; 0x78, 0x7C rates (Q31)
    mov eax, [r12+0x78]
    cmp eax, 0x80000000
    ja .c78
    mov [rbx+S_MR], rax
    mov eax, [r12+0x7C]
    cmp eax, 0x80000000
    ja .c7c
    mov [rbx+S_XR], rax
    ; 0xB4 termination policy
    mov eax, [r12+0xB4]
    test eax, ~7
    jnz .cb4
    test eax, 3
    jz .cb4
    mov [rbx+S_POLICY], rax
    ; 0x80 generation limit
    mov rcx, [r12+0x80]
    test eax, 1
    jnz .gl_ok
    test rcx, rcx
    jnz .c80
.gl_ok:
    mov [rbx+S_GLIM], rcx
    ; 0x88 evaluation limit
    mov rcx, [r12+0x88]
    test eax, 2
    jz .el_zero
    cmp rcx, [rbx+S_P]
    jb .budget
    jmp .el_ok
.el_zero:
    test rcx, rcx
    jnz .c88
.el_ok:
    mov [rbx+S_ELIM], rcx
    ; 0xB8 target: zero unless policy bit 2; a finite double when (v2) 0xC0 holds 2
    mov rcx, [r12+0xB8]
    test eax, 4
    jnz .tg_set
    test rcx, rcx
    jnz .cb8
    jmp .tg_ok
.tg_set:
    cmp qword [rbx+S_VER], 2
    jne .tg_ok
    cmp dword [r12+0xC0], 2
    jne .tg_ok
    mov rdx, rcx
    shr rdx, 52
    and edx, 0x7FF
    cmp edx, 0x7FF
    je .cb8
.tg_ok:
    mov [rbx+S_TARGET], rcx
    ; 0x98 random mode
    mov eax, [r12+0x98]
    cmp eax, 1
    jb .c98
    cmp eax, 2
    ja .c98
    ; 0x9C, 0xA0, 0xA4 checkpoint and migration: later releases
    cmp dword [r12+0x9C], 0
    jne .l9c
    cmp dword [r12+0xA0], 0
    jne .la0
    cmp dword [r12+0xA4], 0
    jne .la4
    ; 0xA8 memory limit
    cmp qword [r12+0xA8], 0
    je .ca8
    ; 0xB0 instruction set
    mov eax, [r12+0xB0]
    test eax, 1
    jz .cpu
    test eax, ~15
    jnz .cb0
    ; 0xC0 fitness type: v1 as dev1; v2 accepts 1 and 2
    mov eax, [r12+0xC0]
    cmp eax, 1
    je .ft_ok
    cmp eax, 2
    jne .cc0
    cmp qword [rbx+S_VER], 2
    je .ft_ok
    CFAIL R_LATER, 0xC0
.ft_ok:
    mov [rbx+S_FT], rax
    ; 0xC4 output flags
    mov eax, [r12+0xC4]
    test eax, ~1
    jnz .cc4
    mov [rbx+S_OFLAGS], rax
    ; 0xC8 statistics interval
    mov eax, [r12+0xC8]
    mov [rbx+S_SINT], rax
    ; v2: bounds and step (0xD0, 0xD8, 0xE0), then reserved 0xCC-0xCF and 0xE8-0xFF; v1: reserved 0xCC-0xFF
    cmp qword [rbx+S_VER], 2
    jne .rsv1
    call i_bounds
    test eax, eax
    jz .rsv2
    ret
.rsv2:
    lea r12, [rbx+S_CFG]
    mov ecx, 0xCC
.rsv2a:
    cmp byte [r12+rcx], 0
    jne .rsv_bad
    inc ecx
    cmp ecx, 0xD0
    jb .rsv2a
    mov ecx, 0xE8
.rsv2b:
    cmp byte [r12+rcx], 0
    jne .rsv_bad
    inc ecx
    cmp ecx, 256
    jb .rsv2b
    jmp .rsv_done
.rsv1:
    mov ecx, 0xCC
.rsv:
    cmp byte [r12+rcx], 0
    jne .rsv_bad
    inc ecx
    cmp ecx, 256
    jb .rsv
.rsv_done:
    mov rax, [r12+0x08]
    mov [rbx+S_ISLAND], rax
    ; derived: element genomes have W = L words of 8 bytes and no padding
    cmp qword [rbx+S_ELEM], 0
    je .bin_w
    mov rax, [rbx+S_L]
    mov [rbx+S_W], rax
    shl rax, 3
    mov [rbx+S_G], rax
    mov qword [rbx+S_LMASK], -1
    xor eax, eax
    ret
.bin_w:
    ; derived: W, G, last mask
    mov rax, [rbx+S_L]
    add rax, 63
    shr rax, 6
    mov [rbx+S_W], rax
    shl rax, 3
    mov [rbx+S_G], rax
    mov rcx, [rbx+S_L]
    and ecx, 63
    mov rax, -1
    jz .lm
    mov rax, 1
    shl rax, cl
    dec rax
.lm:
    mov [rbx+S_LMASK], rax
    xor eax, eax
    ret
.rsv_bad:
    mov eax, R_CONFIG
    mov edx, ecx
    ret
.c0:   CFAIL R_CONFIG, 0
.proto: CFAIL R_PROTO, 4
.c6:   CFAIL R_CONFIG, 6
.c10:  CFAIL R_CONFIG, 0x10
.c50:  CFAIL R_CONFIG, 0x50
.ovf50: CFAIL R_POPOVF, 0x50
.g54:  CFAIL R_GENOME, 0x54
.c58:  CFAIL R_CONFIG, 0x58
.c5c:  CFAIL R_CONFIG, 0x5C
.c60:  CFAIL R_CONFIG, 0x60
.c64:  CFAIL R_CONFIG, 0x64
.c68:  CFAIL R_CONFIG, 0x68
.c6c:  CFAIL R_CONFIG, 0x6C
.c70:  CFAIL R_CONFIG, 0x70
.c74:  CFAIL R_CONFIG, 0x74
.c78:  CFAIL R_CONFIG, 0x78
.c7c:  CFAIL R_CONFIG, 0x7C
.cb4:  CFAIL R_CONFIG, 0xB4
.c80:  CFAIL R_CONFIG, 0x80
.budget: CFAIL R_BUDGET, 0x88
.c88:  CFAIL R_CONFIG, 0x88
.cb8:  CFAIL R_CONFIG, 0xB8
.c98:  CFAIL R_CONFIG, 0x98
.l9c:  CFAIL R_LATER, 0x9C
.la0:  CFAIL R_LATER, 0xA0
.la4:  CFAIL R_LATER, 0xA4
.ca8:  CFAIL R_CONFIG, 0xA8
.cpu:  CFAIL R_CPU, 0xB0
.cb0:  CFAIL R_CONFIG, 0xB0
.cc0:  CFAIL R_CONFIG, 0xC0
.cc4:  CFAIL R_CONFIG, 0xC4

; ---------------------------------------------------------------------------------------------------------------------
; i_bounds (v2): LowerBound, UpperBound, MutationStep by genome type (docs/formats-dev2.md 2)
; ---------------------------------------------------------------------------------------------------------------------
%macro NOTFINITE 2              ; NOTFINITE reg, label: jump if the double bits in reg are inf or NaN (clobbers rdx)
    mov rdx, %1
    shr rdx, 52
    and edx, 0x7FF
    cmp edx, 0x7FF
    je %2
%endmacro
%macro ABSABOVE 2               ; ABSABOVE reg, label: jump if |double| > 2^20 (clobbers xmm0)
    movq xmm0, %1
    andpd xmm0, [K_ABS]
    ucomisd xmm0, [K_LIM20]
    ja %2
%endmacro
i_bounds:
    lea r12, [rbx+S_CFG]
    mov r8, [r12+0xD0]
    mov r9, [r12+0xD8]
    mov r10, [r12+0xE0]
    mov [rbx+S_LO], r8
    mov [rbx+S_HI], r9
    mov [rbx+S_STEP], r10
    mov rax, [rbx+S_GT]
    cmp rax, 1
    je .zero3
    cmp rax, 5
    je .zero3
    cmp rax, 4
    je .flt
    mov r11, 0x3FFFFFFFFFFFFFFF ; 2^62 - 1
    cmp rax, 2
    jne .sint
    cmp r8, r11                 ; unsigned: lo <= 2^62 - 1
    ja .fd0
    cmp r9, r11
    ja .fd8
    cmp r9, r8
    jb .fd8
    jmp .istep
.sint:
    mov rdx, r11
    neg rdx                     ; -(2^62 - 1)
    cmp r8, rdx
    jl .fd0
    cmp r8, r11
    jg .fd0
    cmp r9, rdx
    jl .fd8
    cmp r9, r11
    jg .fd8
    cmp r9, r8
    jl .fd8
.istep:
    cmp qword [rbx+S_MM], 3
    jne .step0
    test r10, r10
    jz .fe0
    mov rdx, 0x2000000000000000 ; 2^61
    cmp r10, rdx
    ja .fe0
    jmp .ok
.flt:
    NOTFINITE r8, .fd0
    ABSABOVE r8, .fd0
    NOTFINITE r9, .fd8
    ABSABOVE r9, .fd8
    movq xmm0, r9
    movq xmm1, r8
    ucomisd xmm0, xmm1
    jb .fd8                     ; hi < lo
    subsd xmm0, xmm1
    movsd [rbx+S_SPAN], xmm0    ; hi - lo
    cmp qword [rbx+S_MM], 4
    jne .step0
    NOTFINITE r10, .fe0
    movq xmm0, r10
    xorpd xmm1, xmm1
    ucomisd xmm0, xmm1
    jbe .fe0                    ; step must be > 0
    ucomisd xmm0, [K_LIM20]
    ja .fe0
    jmp .ok
.step0:
    test r10, r10
    jnz .fe0
    jmp .ok
.zero3:
    test r8, r8
    jnz .fd0
    test r9, r9
    jnz .fd8
    test r10, r10
    jnz .fe0
.ok:
    xor eax, eax
    ret
.fd0: CFAIL R_CONFIG, 0xD0
.fd8: CFAIL R_CONFIG, 0xD8
.fe0: CFAIL R_CONFIG, 0xE0

; ---------------------------------------------------------------------------------------------------------------------
; i_fitness_compat: the built-in function against the configuration (docs/formats-dev2.md 1)
; ---------------------------------------------------------------------------------------------------------------------
i_fitness_compat:
    mov rax, [rbx+S_FID]
    mov rcx, [rbx+S_GT]
    mov rdx, [rbx+S_FT]
    cmp qword [rbx+S_VER], 1
    jne .v2
    test rax, rax
    jnz .abi4                   ; v1: GA.ONEMAX only
    jmp .refs
.v2:
    cmp rax, 6
    ja .module
    test rax, rax
    jz .onemax
    cmp rax, 1
    je .sphere
    cmp rax, 5
    je .tsp
    cmp rax, 6
    je .knap
    cmp rcx, 4                  ; 2, 3, 4: ROSENBROCK, RASTRIGIN, ACKLEY
    jne .abi54
    cmp rdx, 2
    jne .abic0
    cmp rax, 2
    jne .refs
    cmp qword [rbx+S_L], 2
    jb .c58
    jmp .refs
.onemax:
    cmp rcx, 1
    jne .abi54
    cmp rdx, 1
    jne .abic0
    jmp .refs
.sphere:
    cmp rcx, 2
    jb .abi54
    cmp rcx, 4
    ja .abi54
    je .sph_f
    cmp rdx, 1
    jne .abic0
    mov r8, [rbx+S_LO]
    cmp r8, -1048576
    jl .cd0
    cmp r8, 1048576
    jg .cd0
    mov r8, [rbx+S_HI]
    cmp r8, -1048576
    jl .cd8
    cmp r8, 1048576
    jg .cd8
    jmp .refs
.sph_f:
    cmp rdx, 2
    jne .abic0
    jmp .refs
.tsp:
    cmp rcx, 5
    jne .abi54
    cmp rdx, 1
    jne .abic0
    jmp .refs
.knap:
    cmp rcx, 1
    jne .abi54
    cmp rdx, 1
    jne .abic0
    cmp qword [rbx+S_L], MAXE
    ja .c58
.refs:
    xor ecx, ecx
    cmp rax, 5
    jb .need
    mov ecx, 1                  ; TSP and KNAPSACK take a reference
.need:
    cmp qword [rbx+S_HAVEREF], 0
    jne .have
    test ecx, ecx
    jnz .missing
    xor eax, eax
    ret
.have:
    test ecx, ecx
    jz .abi4
    xor eax, eax
    ret
.missing: CFAIL R_MISSING, 4
.abi4:  CFAIL R_ABI, 4
.abi54: CFAIL R_ABI, 0x54
.abic0: CFAIL R_ABI, 0xC0
.module: CFAIL R_MODULE, 0
.c58:   CFAIL R_CONFIG, 0x58
.cd0:   CFAIL R_CONFIG, 0xD0
.cd8:   CFAIL R_CONFIG, 0xD8

; ---------------------------------------------------------------------------------------------------------------------
; i_reference_header: GA.REFERENCE header (docs/formats-dev2.md 3)
; ---------------------------------------------------------------------------------------------------------------------
i_reference_header:
    cmp qword [rbx+S_HAVEREF], 0
    je .ok
    mov r15, [rbx+S_CTX]
    mov r12, [r15+CTX_IN]
    add r12, [rbx+S_REFOFF]
    mov r13, [rbx+S_REFLEN]
    cmp r13, 32
    jb .r0
    cmp dword [r12], 'GARF'
    jne .r0
    cmp word [r12+4], 1
    jne .r4
    cmp word [r12+6], 32
    jne .r6
    mov ecx, 2
    cmp qword [rbx+S_FID], 5
    jne .kind
    mov ecx, 1
.kind:
    cmp [r12+8], ecx
    jne .r8
    mov eax, [r12+12]
    cmp rax, [rbx+S_L]
    jne .r12
    mov rax, [r12+16]
    cmp ecx, 1
    jne .cap2
    test rax, rax
    jnz .r16
    jmp .capok
.cap2:
    mov rdx, 0x4000000000000000 ; 2^62
    cmp rax, rdx
    ja .r16
.capok:
    mov [rbx+S_CAP], rax
    cmp qword [r12+24], 0
    jne .r24
    mov rax, [rbx+S_L]
    cmp ecx, 1
    jne .len2
    imul rax, rax               ; n^2 (n <= 2^24)
    shl rax, 3
    jmp .len
.len2:
    shl rax, 4                  ; 2n x 8
.len:
    add rax, 32
    cmp rax, r13
    jne .r0
.ok:
    xor eax, eax
    ret
.r0:  CFAIL R_REF, 0
.r4:  CFAIL R_REF, 4
.r6:  CFAIL R_REF, 6
.r8:  CFAIL R_REF, 8
.r12: CFAIL R_REF, 12
.r16: CFAIL R_REF, 16
.r24: CFAIL R_REF, 24

; ---------------------------------------------------------------------------------------------------------------------
; i_population_header: GA.POPULATION header checks (no arena needed).
; ---------------------------------------------------------------------------------------------------------------------
i_population_header:
    cmp qword [rbx+S_HAVEPOP], 0
    je .none
    mov r15, [rbx+S_CTX]
    mov r12, [r15+CTX_IN]
    add r12, [rbx+S_POPOFF]
    mov r13, [rbx+S_POPLEN]
    cmp r13, 64
    jb .p0
    cmp dword [r12], 'GAPO'
    jne .p0
    cmp word [r12+4], 1
    jne .p4
    cmp word [r12+6], 64
    jne .p6
    mov eax, [r12+8]
    cmp rax, [rbx+S_GT]
    jne .p8
    mov eax, [r12+12]
    cmp rax, [rbx+S_L]
    jne .p12
    mov eax, [r12+16]
    cmp rax, [rbx+S_P]
    jne .p16
    mov eax, [r12+20]
    cmp rax, [rbx+S_G]
    jne .p20
    mov eax, [r12+24]
    cmp rax, [rbx+S_FT]
    jne .p24
    test dword [r12+28], ~1
    jnz .p28
    mov ecx, 48
.rsv:
    cmp byte [r12+rcx], 0
    jne .p48
    inc ecx
    cmp ecx, 64
    jb .rsv
    ; slot length = 64 + P*(16+G)   (bounded: P <= 2^24, G <= 2^21)
    mov rax, [rbx+S_G]
    add rax, 16
    imul rax, [rbx+S_P]
    add rax, 64
    cmp rax, r13
    jne .p0
.none:
    xor eax, eax
    ret
.p0:  CFAIL R_GENOME, 0
.p4:  CFAIL R_GENOME, 4
.p6:  CFAIL R_GENOME, 6
.p8:  CFAIL R_GENOME, 8
.p12: CFAIL R_GENOME, 12
.p16: CFAIL R_GENOME, 16
.p20: CFAIL R_GENOME, 20
.p24: CFAIL R_GENOME, 24
.p28: CFAIL R_GENOME, 28
.p48: CFAIL R_GENOME, 48

; ---------------------------------------------------------------------------------------------------------------------
; i_layout: arena requirement, region pointers; statistics capacity and output requirement.
; ---------------------------------------------------------------------------------------------------------------------
%macro PLACE 2                  ; PLACE slot, bytes(register): S[slot] = cursor; cursor += A64(bytes)
    mov [rbx+%1], r14
    add %2, 63
    and %2, -64
    add r14, %2
%endmacro
i_layout:
    mov r15, [rbx+S_CTX]
    mov rdi, [rbx+S_P]
    mov rsi, [rbx+S_G]
    call ga_required_arena
    cmp qword [rbx+S_GT], 5     ; dev2: operator workspace, permutations only
    jne .noop
    mov rcx, [rbx+S_G]
    add rcx, 63
    and rcx, -64
    add rax, rcx
    jnc .noop
    mov rax, -1
.noop:
    cmp qword [rbx+S_HAVEREF], 0
    je .noref
    mov rcx, [rbx+S_REFLEN]
    add rcx, 63
    and rcx, -64
    add rax, rcx
    jnc .noref
    mov rax, -1
.noref:
    mov rcx, [rbx+S_CFG+0xA8]   ; memory limit
    mov rdx, [r15+CTX_ARENALEN]
    cmp rcx, rdx
    jbe .lim
    mov rcx, rdx
.lim:
    cmp rax, rcx
    ja .arena
    lea r14, [rbx+S_SIZE]       ; cursor
    mov r8, [rbx+S_P]
    mov rax, r8
    imul rax, [rbx+S_G]
    mov rcx, rax
    PLACE S_CUR, rcx
    mov rcx, rax
    PLACE S_NXT, rcx
    lea rcx, [r8*8]
    PLACE S_CURF, rcx
    lea rcx, [r8*8]
    PLACE S_NXTF, rcx
    lea rcx, [r8*8]
    PLACE S_CURID, rcx
    lea rcx, [r8*8]
    PLACE S_NXTID, rcx
    lea rcx, [r8*4]
    PLACE S_ORDER, rcx
    lea rcx, [r8*4]
    PLACE S_OTMP, rcx
    mov rcx, [rbx+S_G]
    PLACE S_SCRATCH, rcx
    cmp qword [rbx+S_GT], 5
    jne .p_noop
    mov rcx, [rbx+S_G]
    PLACE S_OPWORK, rcx
.p_noop:
    cmp qword [rbx+S_HAVEREF], 0
    je .p_noref
    mov rcx, [rbx+S_REFLEN]
    PLACE S_REF, rcx
.p_noref:
    ; ---- statistics capacity: maxgen ----
    mov r9, -1                  ; unbounded
    mov rax, [rbx+S_POLICY]
    test eax, 1
    jz .no_g
    mov r9, [rbx+S_GLIM]
.no_g:
    test eax, 2
    jz .no_e
    mov rax, [rbx+S_ELIM]
    sub rax, [rbx+S_P]
    mov rcx, [rbx+S_P]
    sub rcx, [rbx+S_E]
    xor edx, edx
    div rcx
    cmp rax, r9
    jae .no_e
    mov r9, rax
.no_e:
    mov r10, 1                  ; records
    mov rcx, [rbx+S_SINT]
    test rcx, rcx
    jz .sc
    mov rax, r9
    xor edx, edx
    div rcx
    add rax, 1
    jc .outcap
    add r10, rax
    jc .outcap
.sc:
    ; ---- output: dir + status + result + stats + population ----
    mov rax, 3
    add rax, [rbx+S_OFLAGS]
    mov [rbx+S_NDIR], rax
    imul rax, rax, 24
    add rax, 16 + 64 + 64       ; directory, status, result header
    add rax, [rbx+S_G]          ; result genome
    add rax, 32                 ; statistics header
    mov r11, rax
    mov rax, r10
    mov rcx, 48
    mul rcx
    jc .outcap
    add r11, rax
    jc .outcap
    cmp qword [rbx+S_OFLAGS], 0
    je .nopop
    mov rax, [rbx+S_G]
    add rax, 16
    imul rax, [rbx+S_P]         ; bounded, see above
    add rax, 64
    add r11, rax
    jc .outcap
.nopop:
    cmp r11, [r15+CTX_OUTCAP]
    ja .outcap
    mov [rbx+S_MAXOUT], r11
    xor eax, eax
    ret
.arena:  CFAIL R_ARENA, 0xA8
.outcap: CFAIL R_OUTCAP, 0

; ---------------------------------------------------------------------------------------------------------------------
; i_population_load: generation 0.  Supplied: copy once, validating ids and each genome by type.  Otherwise draw it.
; ---------------------------------------------------------------------------------------------------------------------
i_population_load:
    cmp qword [rbx+S_HAVEPOP], 0
    je .generate
    mov r15, [rbx+S_CTX]
    mov r12, [r15+CTX_IN]
    add r12, [rbx+S_POPOFF]
    add r12, 64                 ; first record
    xor r13, r13                ; candidate index
    xor r14, r14                ; previous id
.rec:
    mov rax, [r12]              ; id (read once)
    test rax, rax
    jz .bad
    cmp rax, -1
    je .bad
    cmp rax, r14
    jbe .bad
    mov r14, rax
    mov rdx, [rbx+S_CURID]
    mov [rdx+r13*8], rax
    mov rdi, [rbx+S_CUR]
    mov rax, r13
    imul rax, [rbx+S_G]
    add rdi, rax
    push rdi
    lea rsi, [r12+16]
    mov rcx, [rbx+S_W]
    rep movsq
    pop rdi                     ; the private copy
    call i_genome_valid
    test eax, eax
    jnz .bad
    mov rax, [rbx+S_G]
    lea r12, [r12+rax+16]
    inc r13
    cmp r13, [rbx+S_P]
    jb .rec
    lea rax, [r14+1]
    mov [rbx+S_NEXTID], rax
    xor eax, eax
    ret
.bad:
    mov eax, R_GENOME
    mov rdx, [rbx+S_G]
    add rdx, 16
    imul rdx, r13
    add rdx, 64
    ret
.generate:
    xor r13, r13
.cand:
    mov rdx, [rbx+S_CURID]
    lea rax, [r13+1]
    mov [rdx+r13*8], rax
    mov rdi, [rbx+S_CUR]
    mov rax, r13
    imul rax, [rbx+S_G]
    add rdi, rax
    call i_init_candidate
    inc r13
    cmp r13, [rbx+S_P]
    jb .cand
    lea rax, [r13+1]
    mov [rbx+S_NEXTID], rax
    xor eax, eax
    ret

; i_genome_valid: rdi = genome (private copy) -> eax 0 valid, 1 not
i_genome_valid:
    mov rax, [rbx+S_GT]
    cmp rax, 1
    je .bin
    cmp rax, 4
    je .flt
    cmp rax, 5
    je .perm
    xor ecx, ecx                ; integers within [lo, hi], signed
.il:
    cmp rcx, [rbx+S_L]
    jae .ok
    mov rdx, [rdi+rcx*8]
    cmp rdx, [rbx+S_LO]
    jl .no
    cmp rdx, [rbx+S_HI]
    jg .no
    inc rcx
    jmp .il
.flt:
    xor ecx, ecx                ; doubles finite and within [lo, hi]
.fl:
    cmp rcx, [rbx+S_L]
    jae .ok
    mov rdx, [rdi+rcx*8]
    shr rdx, 52
    and edx, 0x7FF
    cmp edx, 0x7FF
    je .no
    movsd xmm0, [rdi+rcx*8]
    ucomisd xmm0, [rbx+S_LO]
    jb .no
    ucomisd xmm0, [rbx+S_HI]
    ja .no
    inc rcx
    jmp .fl
.perm:
    push rdi                    ; each of 0..L-1 exactly once
    mov rdi, [rbx+S_OPWORK]
    mov rcx, [rbx+S_L]
    add rcx, 63
    shr rcx, 6
    xor eax, eax
    rep stosq
    pop rdi
    mov r8, [rbx+S_OPWORK]
    xor ecx, ecx
.pl:
    cmp rcx, [rbx+S_L]
    jae .ok
    mov rdx, [rdi+rcx*8]
    cmp rdx, [rbx+S_L]
    jae .no
    bts [r8], rdx
    jc .no
    inc rcx
    jmp .pl
.bin:
    mov rcx, [rbx+S_W]          ; padding bits zero (dev1)
    mov rax, [rdi+rcx*8-8]
    mov rcx, [rbx+S_LMASK]
    not rcx
    test rax, rcx
    jnz .no
.ok:
    xor eax, eax
    ret
.no:
    mov eax, 1
    ret

; ---------------------------------------------------------------------------------------------------------------------
; i_reference_load: copy GA.REFERENCE once into the arena, then validate its elements on the copy
; ---------------------------------------------------------------------------------------------------------------------
i_reference_load:
    cmp qword [rbx+S_HAVEREF], 0
    je .ok
    mov r15, [rbx+S_CTX]
    mov rsi, [r15+CTX_IN]
    add rsi, [rbx+S_REFOFF]
    mov rdi, [rbx+S_REF]
    mov rcx, [rbx+S_REFLEN]
    rep movsb
    mov r12, [rbx+S_REF]
    add r12, 32                 ; elements
    mov r9, [rbx+S_L]           ; n
    mov r10, 0x10000000000      ; 2^40
    cmp qword [rbx+S_FID], 5
    jne .knap
    xor r11, r11                ; row
.row:
    cmp r11, r9
    jae .ok
    xor r8, r8                  ; column
.col:
    cmp r8, r9
    jae .nrow
    mov rax, r11
    imul rax, r9
    add rax, r8                 ; element index
    mov rdx, [r12+rax*8]
    test rdx, rdx
    js .bad
    cmp rdx, r10
    ja .bad
    cmp r8, r11
    jne .ncol
    test rdx, rdx               ; diagonal is zero
    jnz .bad
.ncol:
    inc r8
    jmp .col
.nrow:
    inc r11
    jmp .row
.knap:
    lea rcx, [r9+r9]            ; 2n elements
    xor eax, eax
.kl:
    cmp rax, rcx
    jae .ok
    mov rdx, [r12+rax*8]
    test rdx, rdx
    js .bad
    cmp rdx, r10
    ja .bad
    inc rax
    jmp .kl
.ok:
    xor eax, eax
    ret
.bad:
    lea rdx, [rax*8+32]         ; detail: the element's offset in the slot
    mov eax, R_REF
    ret

; ---------------------------------------------------------------------------------------------------------------------
; helpers on the current population
; ---------------------------------------------------------------------------------------------------------------------
; i_better: rax better than rdx under the configured direction?  -> CF/flags not used; returns al = 1/0
%macro BETTER_JUMP 3            ; BETTER_JUMP x, y, label: jump to label if x strictly better than y
    cmp qword [rbx+S_FT], 2
    je %%f
    cmp qword [rbx+S_MAX], 0
    je %%min
    cmp %1, %2
    jg %3
    jmp %%no
%%min:
    cmp %1, %2
    jl %3
    jmp %%no
%%f:                            ; doubles (never NaN: finite results are enforced)
    movq xmm6, %1
    movq xmm7, %2
    cmp qword [rbx+S_MAX], 0
    je %%fmin
    ucomisd xmm6, xmm7
    ja %3
    jmp %%no
%%fmin:
    ucomisd xmm7, xmm6
    ja %3
%%no:
%endmacro

; i_evaluate: fitness of candidates [rsi, P) of the population at rdi into the fitness array at rdx (in place)
i_evaluate:
    push r12
    push r13
    push r14
    push rbp
    sub rsp, 8
    mov r12, rdi
    mov r13, rsi
    mov r14, rdx
.c:
    cmp r13, [rbx+S_P]
    jae .done
    mov rdi, r13
    imul rdi, [rbx+S_G]
    add rdi, r12
    call i_fitness
    cmp qword [rbx+S_FT], 2
    jne .store
    mov rdx, rax
    shr rdx, 52
    and edx, 0x7FF
    cmp edx, 0x7FF
    je .badfit
.store:
    mov [r14+r13*8], rax
    inc r13
    jmp .c
.done:
    add rsp, 8
    pop rbp
    pop r14
    pop r13
    pop r12
    ret
.badfit:                        ; INVALID_FITNESS_RESULT: back to ga_run's frame, refuse, clear the output
    mov r15, [rbx+S_CTX]
    mov rsp, [rbx+S_RSP]
    mov eax, R_FITRES
    xor edx, edx
    jmp refuse

; i_summary: best (first in population order), worst and the exact 128-bit sum of the current fitness
i_summary:
    mov rsi, [rbx+S_CURF]
    mov rax, [rsi]
    mov [rbx+S_BEST], rax
    mov [rbx+S_WORST], rax
    xor eax, eax
    mov [rbx+S_BESTI], rax
    xor r8, r8                  ; sum lo
    xor r9, r9                  ; sum hi
    xor rcx, rcx
.c:
    mov rax, [rsi+rcx*8]
    mov r10, rax
    sar r10, 63
    add r8, rax
    adc r9, r10
    mov rdx, [rbx+S_BEST]
    BETTER_JUMP rax, rdx, .newbest
    jmp .chkworst
.newbest:
    mov [rbx+S_BEST], rax
    mov [rbx+S_BESTI], rcx
.chkworst:
    mov rdx, [rbx+S_WORST]
    BETTER_JUMP rdx, rax, .newworst
    jmp .next
.newworst:
    mov [rbx+S_WORST], rax
.next:
    inc rcx
    cmp rcx, [rbx+S_P]
    jb .c
    mov [rbx+S_SUMLO], r8
    mov [rbx+S_SUMHI], r9
    cmp qword [rbx+S_FT], 2
    jne .sdone
    xorpd xmm0, xmm0            ; doubles: the sum in population order
    xor ecx, ecx
.fs:
    addsd xmm0, [rsi+rcx*8]
    inc rcx
    cmp rcx, [rbx+S_P]
    jb .fs
    movq rax, xmm0
    mov [rbx+S_SUMLO], rax
    mov qword [rbx+S_SUMHI], 0
.sdone:
    ret

; i_record: append a statistics record for the current generation
i_record:
    call i_summary
    mov rdi, [rbx+S_SCOUNT]
    imul rdi, rdi, 48
    add rdi, [rbx+S_SREC]
    mov rax, [rbx+S_GEN]
    mov [rdi], rax
    mov [rbx+S_LASTSG], rax
    mov rax, [rbx+S_EVALS]
    mov [rdi+8], rax
    mov rax, [rbx+S_BEST]
    mov [rdi+16], rax
    mov rax, [rbx+S_WORST]
    mov [rdi+24], rax
    mov rax, [rbx+S_SUMLO]
    mov [rdi+32], rax
    mov rax, [rbx+S_SUMHI]
    mov [rdi+40], rax
    inc qword [rbx+S_SCOUNT]
    ret

; i_select: one parent index -> rax
i_select:
    push r12
    push r13
    push r14
    mov rax, [rbx+S_SEL]
    cmp rax, 2
    je .rank
    cmp rax, 3
    je .uniform
    ; tournament
    lea rdi, [rbx+S_RNG]
    mov rsi, [rbx+S_P]
    call ga_rng_uniform
    mov r12, rax                ; best
    mov r13, [rbx+S_K]
    dec r13
.t:
    lea rdi, [rbx+S_RNG]
    mov rsi, [rbx+S_P]
    call ga_rng_uniform
    mov rsi, [rbx+S_CURF]
    mov rcx, [rsi+rax*8]
    mov rdx, [rsi+r12*8]
    BETTER_JUMP rcx, rdx, .take
    jmp .tn
.take:
    mov r12, rax
.tn:
    dec r13
    jnz .t
    mov rax, r12
    jmp .out
.uniform:
    lea rdi, [rbx+S_RNG]
    mov rsi, [rbx+S_P]
    call ga_rng_uniform
    jmp .out
.rank:
    ; u = uniform(P(P+1)/2); largest r with r(r+1)/2 <= u; parent = order[P-1-r]
    mov rsi, [rbx+S_P]
    lea rax, [rsi+1]
    imul rsi, rax
    shr rsi, 1
    lea rdi, [rbx+S_RNG]
    call ga_rng_uniform
    mov r14, rax                ; u
    xor r12, r12                ; lo
    mov r13, [rbx+S_P]
    dec r13                     ; hi
.bs:
    cmp r12, r13
    jae .found
    lea rax, [r12+r13+1]
    shr rax, 1                  ; mid
    lea rcx, [rax+1]
    imul rcx, rax
    shr rcx, 1
    cmp rcx, r14
    ja .lower
    mov r12, rax
    jmp .bs
.lower:
    lea r13, [rax-1]
    jmp .bs
.found:
    mov rax, [rbx+S_P]
    dec rax
    sub rax, r12
    mov rcx, [rbx+S_ORDER]
    mov eax, [rcx+rax*4]
.out:
    pop r14
    pop r13
    pop r12
    ret

; i_sort: order = indices 0..P-1 stably sorted best first (bottom-up merge sort, ORDER/OTMP ping-pong)
i_sort:
    push r12
    push r13
    push r14
    push r15
    push rbp
    mov rdi, [rbx+S_ORDER]
    xor ecx, ecx
.init:
    mov [rdi+rcx*4], ecx
    inc rcx
    cmp rcx, [rbx+S_P]
    jb .init
    mov r12, [rbx+S_ORDER]      ; source
    mov r13, [rbx+S_OTMP]       ; destination
    mov r14, 1                  ; run width
    mov rbp, [rbx+S_CURF]
.pass:
    cmp r14, [rbx+S_P]
    jae .sorted
    xor r15, r15                ; left start
.merge:
    cmp r15, [rbx+S_P]
    jae .pass_done
    ; mid = min(left+w, P), right end = min(left+2w, P)
    lea r8, [r15+r14]
    cmp r8, [rbx+S_P]
    jbe .m1
    mov r8, [rbx+S_P]
.m1:
    lea r9, [r8+r14]
    cmp r9, [rbx+S_P]
    jbe .m2
    mov r9, [rbx+S_P]
.m2:
    mov r10, r15                ; i (left)
    mov r11, r8                 ; j (right)
    mov rsi, r15                ; k (out)
.mloop:
    cmp rsi, r9
    jae .mdone
    cmp r10, r8
    jae .takeright
    cmp r11, r9
    jae .takeleft
    mov eax, [r12+r11*4]        ; right index
    mov edx, [r12+r10*4]        ; left index
    mov rcx, [rbp+rax*8]
    mov rdi, [rbp+rdx*8]
    BETTER_JUMP rcx, rdi, .takeright    ; right only when strictly better: stable
.takeleft:
    mov eax, [r12+r10*4]
    mov [r13+rsi*4], eax
    inc r10
    inc rsi
    jmp .mloop
.takeright:
    mov eax, [r12+r11*4]
    mov [r13+rsi*4], eax
    inc r11
    inc rsi
    jmp .mloop
.mdone:
    mov r15, r9
    jmp .merge
.pass_done:
    xchg r12, r13
    shl r14, 1
    jmp .pass
.sorted:
    cmp r12, [rbx+S_ORDER]
    je .out
    ; result is in OTMP: copy back
    mov rsi, r12
    mov rdi, [rbx+S_ORDER]
    mov rcx, [rbx+S_P]
    rep movsd
.out:
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    ret

; i_genome: rax = pointer to genome rcx of population rdx
%macro GENOME 3                 ; GENOME dest, popbase(mem), index(reg)
    mov %1, %3
    imul %1, [rbx+S_G]
    add %1, %2
%endmacro

; ---------------------------------------------------------------------------------------------------------------------
; i_execute: the evolutionary loop (docs/formats.md section 8) and the output
; ---------------------------------------------------------------------------------------------------------------------
i_execute:
    push r12
    push r13
    push r14
    push r15
    push rbp
    sub rsp, 32                 ; [rsp] a, [rsp+8] b, [rsp+16] c1, [rsp+24] c2
    mov r15, [rbx+S_CTX]
    ; clear the output we may use, then place the statistics records
    mov rdi, [r15+CTX_OUT]
    mov rcx, [rbx+S_MAXOUT]
    xor eax, eax
    rep stosb
    mov rax, [rbx+S_NDIR]
    imul rax, rax, 24
    add rax, 16 + 64 + 64 + 32
    add rax, [rbx+S_G]
    add rax, [r15+CTX_OUT]
    mov [rbx+S_SREC], rax
    mov qword [rbx+S_LASTSG], -1
    ; generation 0
    mov rdi, [rbx+S_CUR]
    xor esi, esi
    mov rdx, [rbx+S_CURF]
    call i_evaluate
    mov rax, [rbx+S_P]
    mov [rbx+S_EVALS], rax
    cmp qword [rbx+S_SINT], 0
    je .loop
    call i_record
.loop:
    ; ---- termination ----
    call i_summary
    xor r12d, r12d
    mov rax, [rbx+S_POLICY]
    test eax, 1
    jz .t2
    mov rcx, [rbx+S_GEN]
    cmp rcx, [rbx+S_GLIM]
    jb .t2
    or r12d, 1
.t2:
    test eax, 2
    jz .t4
    mov rcx, [rbx+S_ELIM]
    sub rcx, [rbx+S_EVALS]      ; remaining budget
    mov rdx, [rbx+S_P]
    sub rdx, [rbx+S_E]
    cmp rcx, rdx
    jae .t4
    or r12d, 2
.t4:
    test eax, 4
    jz .tdone
    mov rcx, [rbx+S_BEST]
    mov rdx, [rbx+S_TARGET]
    cmp qword [rbx+S_FT], 2
    je .tf
    cmp qword [rbx+S_MAX], 0
    je .tmin
    cmp rcx, rdx
    jl .tdone
    or r12d, 4
    jmp .tdone
.tmin:
    cmp rcx, rdx
    jg .tdone
    or r12d, 4
    jmp .tdone
.tf:
    movq xmm6, rcx
    movq xmm7, rdx
    cmp qword [rbx+S_MAX], 0
    je .tfmin
    ucomisd xmm6, xmm7
    jb .tdone                   ; best < target
    or r12d, 4
    jmp .tdone
.tfmin:
    ucomisd xmm6, xmm7
    ja .tdone                   ; best > target
    or r12d, 4
.tdone:
    test r12d, r12d
    jnz .finish
    ; ---- order, elites ----
    cmp qword [rbx+S_E], 0
    jne .sort
    cmp qword [rbx+S_SEL], 2
    jne .elites
.sort:
    call i_sort
.elites:
    xor r13, r13
.el:
    cmp r13, [rbx+S_E]
    jae .children
    mov rcx, [rbx+S_ORDER]
    mov r14d, [rcx+r13*4]       ; source index
    GENOME rsi, [rbx+S_CUR], r14
    GENOME rdi, [rbx+S_NXT], r13
    mov rcx, [rbx+S_W]
    rep movsq
    mov rcx, [rbx+S_CURF]
    mov rax, [rcx+r14*8]
    mov rcx, [rbx+S_NXTF]
    mov [rcx+r13*8], rax
    mov rcx, [rbx+S_CURID]
    mov rax, [rcx+r14*8]
    mov rcx, [rbx+S_NXTID]
    mov [rcx+r13*8], rax
    inc r13
    jmp .el
.children:
    ; r13 = i (starts at E)
.pair:
    cmp r13, [rbx+S_P]
    jae .evaluate
    call i_select
    GENOME rcx, [rbx+S_CUR], rax
    mov [rsp], rcx
    call i_select
    GENOME rcx, [rbx+S_CUR], rax
    mov [rsp+8], rcx
    GENOME rcx, [rbx+S_NXT], r13
    mov [rsp+16], rcx
    lea rax, [r13+1]
    mov rcx, [rbx+S_SCRATCH]
    cmp rax, [rbx+S_P]
    jae .c2s
    GENOME rcx, [rbx+S_NXT], rax
.c2s:
    mov [rsp+24], rcx
    lea rdi, [rbx+S_RNG]
    mov esi, [rbx+S_XR]
    call ga_rng_chance
    test eax, eax
    jz .copy
    mov rax, [rbx+S_XM]
    cmp rax, 5
    je .xox
    cmp rax, 4
    je .xarith
    cmp rax, 3
    je .xuni
    cmp rax, 2
    je .xtwo
    ; single point: c = 1 + uniform(L-1); exchange [c, L)
    lea rdi, [rbx+S_RNG]
    mov rsi, [rbx+S_L]
    dec rsi
    call ga_rng_uniform
    lea r9, [rax+1]
    mov rax, [rbx+S_L]
    jmp .xchg
.xtwo:
    lea rdi, [rbx+S_RNG]
    mov rsi, [rbx+S_L]
    call ga_rng_uniform
    mov r14, rax                ; p
    lea rdi, [rbx+S_RNG]
    mov rsi, [rbx+S_L]
    call ga_rng_uniform         ; q
    mov r9, r14
    cmp r9, rax
    jbe .xchg
    xchg r9, rax
.xchg:
    cmp qword [rbx+S_ELEM], 0
    je .xbits
    mov r8, r9                  ; element genomes: e_exchange(a, b, c1, c2, p, q)
    mov r9, rax
    mov rdi, [rsp]
    mov rsi, [rsp+8]
    mov rdx, [rsp+16]
    mov rcx, [rsp+24]
    call e_exchange
    jmp .mutate
.xox:
    lea rdi, [rbx+S_RNG]
    mov rsi, [rbx+S_L]
    call ga_rng_uniform
    mov r14, rax                ; p
    lea rdi, [rbx+S_RNG]
    mov rsi, [rbx+S_L]
    call ga_rng_uniform         ; q
    mov r8, r14
    mov r9, rax
    cmp r8, r9
    jbe .xox2
    xchg r8, r9
.xox2:
    mov rdi, [rsp]
    mov rsi, [rsp+8]
    mov rdx, [rsp+16]
    mov rcx, [rsp+24]
    call e_ox
    jmp .mutate
.xarith:
    mov rdi, [rsp]
    mov rsi, [rsp+8]
    mov rdx, [rsp+16]
    mov rcx, [rsp+24]
    call e_arith
    jmp .mutate
.xbits:
    ; ga_exchange(a, b, c1, c2, W, p, q): q on the stack
    sub rsp, 16
    mov [rsp], rax
    mov rdi, [rsp+16]
    mov rsi, [rsp+24]
    mov rdx, [rsp+32]
    mov rcx, [rsp+40]
    mov r8, [rbx+S_W]
    call ga_exchange
    add rsp, 16
    jmp .mutate
.xuni:
    cmp qword [rbx+S_ELEM], 0
    je .xuni_bits
    mov rdi, [rsp]
    mov rsi, [rsp+8]
    mov rdx, [rsp+16]
    mov rcx, [rsp+24]
    call e_uniform
    jmp .mutate
.xuni_bits:
    sub rsp, 16
    mov rax, [rbx+S_LMASK]
    mov [rsp], rax
    lea rdi, [rbx+S_RNG]
    mov rsi, [rsp+16]
    mov rdx, [rsp+24]
    mov rcx, [rsp+32]
    mov r8, [rsp+40]
    mov r9, [rbx+S_W]
    call ga_cross_uniform
    add rsp, 16
    jmp .mutate
.copy:
    mov rsi, [rsp]
    mov rdi, [rsp+16]
    mov rcx, [rbx+S_W]
    rep movsq
    mov rsi, [rsp+8]
    mov rdi, [rsp+24]
    mov rcx, [rbx+S_W]
    rep movsq
.mutate:
    mov rdi, [rsp+16]
    call i_mutate
    mov rdi, [rsp+24]
    call i_mutate
    ; identities for the kept children
    mov rcx, [rbx+S_NXTID]
    mov rax, [rbx+S_NEXTID]
    mov [rcx+r13*8], rax
    inc rax
    lea rdx, [r13+1]
    cmp rdx, [rbx+S_P]
    jae .ids
    mov [rcx+rdx*8], rax
    inc rax
.ids:
    mov [rbx+S_NEXTID], rax
    add r13, 2
    jmp .pair
.evaluate:
    mov rdi, [rbx+S_NXT]
    mov rsi, [rbx+S_E]
    mov rdx, [rbx+S_NXTF]
    call i_evaluate
    ; swap current and next
    mov rax, [rbx+S_CUR]
    mov rcx, [rbx+S_NXT]
    mov [rbx+S_CUR], rcx
    mov [rbx+S_NXT], rax
    mov rax, [rbx+S_CURF]
    mov rcx, [rbx+S_NXTF]
    mov [rbx+S_CURF], rcx
    mov [rbx+S_NXTF], rax
    mov rax, [rbx+S_CURID]
    mov rcx, [rbx+S_NXTID]
    mov [rbx+S_CURID], rcx
    mov [rbx+S_NXTID], rax
    mov rax, [rbx+S_P]
    sub rax, [rbx+S_E]
    add [rbx+S_EVALS], rax
    inc qword [rbx+S_GEN]
    mov rcx, [rbx+S_SINT]
    test rcx, rcx
    jz .loop
    mov rax, [rbx+S_GEN]
    xor edx, edx
    div rcx
    test rdx, rdx
    jnz .loop
    call i_record
    jmp .loop
.finish:
    mov [rbx+S_TERM], r12
    mov rax, [rbx+S_GEN]
    cmp rax, [rbx+S_LASTSG]
    je .out
    call i_record
.out:
    call i_output
    add rsp, 32
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    ret

; ---------------------------------------------------------------------------------------------------------------------
; i_output: directory, GA.STATUS, GA.RESULT, GA.STATISTICS (records already in place), GA.POPULATION
; ---------------------------------------------------------------------------------------------------------------------
%macro DIRENT 3                 ; DIRENT index, id, (offset reg)  length in rcx
    mov dword [r12+16+%1*24], %2
    mov [r12+16+%1*24+8], %3
    mov [r12+16+%1*24+16], rcx
%endmacro
i_output:
    push r12
    push r13
    push r14
    call i_summary              ; best of the final population
    mov r15, [rbx+S_CTX]
    mov r12, [r15+CTX_OUT]      ; directory
    mov r13, [rbx+S_NDIR]
    imul r13, r13, 24
    add r13, 16                 ; cursor (offset)
    mov dword [r12], 'GADR'
    mov word [r12+4], 1
    mov rax, [rbx+S_NDIR]
    mov [r12+6], ax
    ; GA.STATUS
    lea rdi, [r12+r13]
    mov dword [rdi], 'GAST'
    mov word [rdi+4], 1
    mov word [rdi+6], 64
    mov dword [rdi+8], 1
    mov rax, [rbx+S_TERM]
    mov [rdi+12], eax
    mov rax, [rbx+S_GEN]
    mov [rdi+16], rax
    mov rax, [rbx+S_EVALS]
    mov [rdi+24], rax
    mov rax, [rbx+S_ISLAND]
    mov [rdi+32], rax
    mov rax, [rbx+S_NEXTID]
    mov [rdi+40], rax
    mov ecx, 64
    DIRENT 0, 0x106, r13
    add r13, 64
    ; GA.RESULT
    lea rdi, [r12+r13]
    mov dword [rdi], 'GARS'
    mov word [rdi+4], 1
    mov word [rdi+6], 64
    mov rax, [rbx+S_GT]
    mov [rdi+8], eax
    mov rax, [rbx+S_L]
    mov [rdi+12], eax
    mov dword [rdi+16], 1
    mov rax, [rbx+S_FT]
    mov [rdi+20], eax
    mov r14, [rbx+S_BESTI]
    mov rcx, [rbx+S_CURID]
    mov rax, [rcx+r14*8]
    mov [rdi+24], rax
    mov rax, [rbx+S_GEN]
    mov [rdi+32], rax
    mov rax, [rbx+S_BEST]
    mov [rdi+40], rax
    add rdi, 64
    GENOME rsi, [rbx+S_CUR], r14
    mov rcx, [rbx+S_W]
    rep movsq
    mov rcx, [rbx+S_G]
    add rcx, 64
    DIRENT 1, 0x101, r13
    add r13, rcx
    ; GA.STATISTICS
    lea rdi, [r12+r13]
    mov dword [rdi], 'GASS'
    mov word [rdi+4], 1
    mov word [rdi+6], 32
    mov dword [rdi+8], 48
    mov rax, [rbx+S_SCOUNT]
    mov [rdi+12], eax
    imul rcx, rax, 48
    add rcx, 32
    DIRENT 2, 0x102, r13
    add r13, rcx
    ; GA.POPULATION
    cmp qword [rbx+S_OFLAGS], 0
    je .total
    lea rdi, [r12+r13]
    ; clear the header area: the reserved statistics capacity may have left nothing here, but be exact
    push rdi
    xor eax, eax
    mov ecx, 8
    rep stosq
    pop rdi
    mov dword [rdi], 'GAPO'
    mov word [rdi+4], 1
    mov word [rdi+6], 64
    mov rax, [rbx+S_GT]
    mov [rdi+8], eax
    mov rax, [rbx+S_L]
    mov [rdi+12], eax
    mov rax, [rbx+S_P]
    mov [rdi+16], eax
    mov rax, [rbx+S_G]
    mov [rdi+20], eax
    mov rax, [rbx+S_FT]
    mov [rdi+24], eax
    mov dword [rdi+28], 1
    mov rax, [rbx+S_ISLAND]
    mov [rdi+32], rax
    mov rax, [rbx+S_GEN]
    mov [rdi+40], rax
    add rdi, 64
    xor r14, r14
.rec:
    mov rcx, [rbx+S_CURID]
    mov rax, [rcx+r14*8]
    mov [rdi], rax
    mov rcx, [rbx+S_CURF]
    mov rax, [rcx+r14*8]
    mov [rdi+8], rax
    add rdi, 16
    GENOME rsi, [rbx+S_CUR], r14
    mov rcx, [rbx+S_W]
    rep movsq
    inc r14
    cmp r14, [rbx+S_P]
    jb .rec
    mov rcx, [rbx+S_G]
    add rcx, 16
    imul rcx, [rbx+S_P]
    add rcx, 64
    DIRENT 3, 0x104, r13
    add r13, rcx
.total:
    mov [r12+8], r13
    mov [r15+CTX_OUTLEN], r13
    mov rax, [rbx+S_GEN]
    mov [r15+CTX_GENS], rax
    mov rax, [rbx+S_EVALS]
    mov [r15+CTX_EVALS], rax
    mov rax, [rbx+S_TERM]
    mov [r15+CTX_TERM], eax
    pop r14
    pop r13
    pop r12
    ret

section .note.GNU-stack noalloc noexec nowrite progbits

; ga_core.asm -- rexxos_umi_ga dev1: the genetic algorithm engine, native x86-64 (NASM), scalar profile.
; Architecture: Tom Dyer.  Specification v0.1: ChatGPT.  Engine: Claude (Opus 5.5), 15 Dec 2026.
; Contract: docs/formats.md.  No I/O, no globals, no OS: everything lives in the caller's ctx, input, arena and
; output.  SysV AMD64 calling convention on every exported symbol.  Baseline x86-64 only (no POPCNT, no SSE).
; Internal routines (prefixed i_) take rbx = engine state and may clobber caller-saved registers.
bits 64
default rel

global ga_run, ga_rng_seed, ga_rng_next, ga_rng_uniform, ga_rng_chance
global ga_onemax, ga_exchange, ga_cross_uniform, ga_mutate_bits, ga_required_arena
global ga_module_version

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
%define R_BUDGET   17
%define R_DIR      18
%define R_OUTCAP   19
%define R_LATER    20

%define MAXP       16777216
%define MAXL       16777216

section .rodata
align 8
ga_module_version: db "rexxos_umi_ga 0.1-dev1 ga_core scalar", 0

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
    call i_directory
    test eax, eax
    jnz refuse
    call i_config
    test eax, eax
    jnz refuse
    call i_population_header
    test eax, eax
    jnz refuse
    call i_layout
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
.not_pop:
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
    cmp word [r12+4], 1
    jne .proto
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
    ; 0x54 genome type
    mov eax, [r12+0x54]
    cmp eax, 1
    je .gt_ok
    cmp eax, 2
    jb .g54
    cmp eax, 5
    ja .g54
    CFAIL R_LATER, 0x54
.gt_ok:
    ; 0x58 L
    mov eax, [r12+0x58]
    test eax, eax
    jz .c58
    cmp eax, MAXL
    ja .c58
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
    ; 0x6C crossover
    mov eax, [r12+0x6C]
    test eax, eax
    jz .c6c
    cmp eax, 3
    ja .c6c
    cmp eax, 1
    jne .xm_ok
    cmp qword [rbx+S_L], 2
    jb .c6c
.xm_ok:
    mov [rbx+S_XM], rax
    ; 0x70 mutation
    mov eax, [r12+0x70]
    cmp eax, 1
    jne .c70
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
    ; 0xB8 target
    mov rcx, [r12+0xB8]
    test eax, 4
    jnz .tg_ok
    test rcx, rcx
    jnz .cb8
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
    ; 0xC0 fitness type
    mov eax, [r12+0xC0]
    cmp eax, 1
    je .ft_ok
    cmp eax, 2
    jne .cc0
    CFAIL R_LATER, 0xC0
.ft_ok:
    ; 0xC4 output flags
    mov eax, [r12+0xC4]
    test eax, ~1
    jnz .cc4
    mov [rbx+S_OFLAGS], rax
    ; 0xC8 statistics interval
    mov eax, [r12+0xC8]
    mov [rbx+S_SINT], rax
    ; reserved 0xCC..0xFF
    mov ecx, 0xCC
.rsv:
    cmp byte [r12+rcx], 0
    jne .rsv_bad
    inc ecx
    cmp ecx, 256
    jb .rsv
    mov rax, [r12+0x08]
    mov [rbx+S_ISLAND], rax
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
    cmp dword [r12+8], 1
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
    cmp dword [r12+24], 1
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
; i_population_load: generation 0.  Supplied: copy once, validating ids and padding.  Otherwise draw it.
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
    lea rsi, [r12+16]
    mov rcx, [rbx+S_W]
    rep movsq
    mov rax, [rdi-8]            ; the last word, from the private copy
    mov rcx, [rbx+S_LMASK]
    not rcx
    test rax, rcx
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
    mov r12, [rbx+S_CUR]
    mov rax, r13
    imul rax, [rbx+S_G]
    add r12, rax
    xor r14, r14
.w:
    lea rdi, [rbx+S_RNG]
    call ga_rng_next
    mov [r12+r14*8], rax
    inc r14
    cmp r14, [rbx+S_W]
    jb .w
    mov rax, [rbx+S_LMASK]
    and [r12+r14*8-8], rax
    inc r13
    cmp r13, [rbx+S_P]
    jb .cand
    lea rax, [r13+1]
    mov [rbx+S_NEXTID], rax
    xor eax, eax
    ret

; ---------------------------------------------------------------------------------------------------------------------
; helpers on the current population
; ---------------------------------------------------------------------------------------------------------------------
; i_better: rax better than rdx under the configured direction?  -> CF/flags not used; returns al = 1/0
%macro BETTER_JUMP 3            ; BETTER_JUMP x, y, label: jump to label if x strictly better than y
    cmp qword [rbx+S_MAX], 0
    je %%min
    cmp %1, %2
    jg %3
    jmp %%no
%%min:
    cmp %1, %2
    jl %3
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
    mov rsi, [rbx+S_W]
    call ga_onemax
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
    lea rdi, [rbx+S_RNG]
    mov rsi, [rsp+16]
    mov edx, [rbx+S_MR]
    mov rcx, [rbx+S_L]
    call ga_mutate_bits
    lea rdi, [rbx+S_RNG]
    mov rsi, [rsp+24]
    mov edx, [rbx+S_MR]
    mov rcx, [rbx+S_L]
    call ga_mutate_bits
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
    mov dword [rdi+8], 1
    mov rax, [rbx+S_L]
    mov [rdi+12], eax
    mov dword [rdi+16], 1
    mov dword [rdi+20], 1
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
    mov dword [rdi+8], 1
    mov rax, [rbx+S_L]
    mov [rdi+12], eax
    mov rax, [rbx+S_P]
    mov [rdi+16], eax
    mov rax, [rbx+S_G]
    mov [rdi+20], eax
    mov dword [rdi+24], 1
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

; ga_guest.asm -- rexxos_umi_ga dev2.1: the GA µMI personality shell (NASM, x86-64, long mode).
; Architecture: Tom Dyer.  Specification v0.1: ChatGPT.  Shell: Claude (Opus 5.5), 15-16 Dec 2026.
; Boot: Muse's µMI BIOS 3 -> ChatGPT's boot.S (with the 4-5 GiB mapping) -> kernel_main here.
; Mailbox: ABI 2 banks exactly as qualified by umi_abi2_witness dev4: DOWN 0x100000000 (ROM to this guest),
; UP 0x101000000.  Bank offsets: 0 boot descriptor / readiness, 0x1000 run header, 0x2000 run envelope,
; 0x200000 Bulk IN / Bulk OUT (8 MiB).  Header: u64 seq@0, gen@8, inv@16, u32 len@24, u32 op/status@28 (zero),
; 32..63 reserved zero.  Envelope parsing: the µMI's own umi_mail::parse, through ga_envelope_parse.
; No private boot, completion or acknowledgement protocol: the parent's sequence word leads, ours answers.
; dev1.1 diagnostics: four TSC stamps per run (sequence seen, admitted, engine done, published) as one text line at
; UP+0x800, inside the ABI 2 readiness/diagnostic page, written before the completion sequence word.  The parent
; converts them with the host TSC rate (QEMU's guest TSC runs at the host TSC rate under both TCG and KVM; the parent
; checks this against its own clock on every run).
; dev2: seven built-in fitness entries, each with its own pkg_sha256 (docs/formats-dev2.md 1; tests/fitness_ids.rex
; checks them against SHA-256 on the Foreign Runtime).  Between invocations the guest halts: 8254 PIT at about 1 kHz
; through the 8259 PIC, IRQ0 on vector 0x20, every other line masked; interrupts are off during a job
; (docs/formats-dev2.md 10).  dev1's PAUSE spin kept one host CPU busy for every waiting guest (grid chat finding,
; REQ-00012021).
; dev2.1: under KVM the timing stamps also come from kvmclock (paravirtual, nanoseconds of the host's clock): on Tom
; Dyer's PC a halting guest's TSC span exceeded the parent's own clock (docs/formats-dev2.md 12).
bits 64
default rel

extern ga_run, ga_envelope_parse
global kernel_main, memset, memcpy

%define DOWN        0x100000000
%define UP          0x101000000
%define BULK        0x200000
%define BULK_CAP    0x800000
%define ARENA       0x800000            ; guest RAM [8 MiB, 32 MiB)
%define ARENA_LEN   0x1800000

; ga_invocation (src/ga_envelope.cpp)
%define IV_OP       0
%define IV_PKG      48
%define IV_PKGN     56
%define IV_ENTRY    64
%define IV_ENTRYN   72
%define IV_JOB      80
%define IV_JOBN     88
%define IV_OFF      112
%define IV_LEN      120

section .rodata
boot_prefix:   db "UMI ABI2 BOOT v=1 gen=", 0
s_hello:       db "GA rexxos_umi_ga 0.1-dev2.1 (Tom Dyer architecture; Claude, Opus 5.5, code): boot", 13, 10, 0
s_ready1:      db "UMI ABI2 READY gen=", 0
s_ready2:      db 10, "personality=rexxos_umi_ga v=0.1-dev2.1 profile=scalar arena=25165824 host=umi wait=hlt", 10, 0
s_gaready:     db "GA READY gen=", 0
; built-in fitness table: 96-byte records, entry at +0 (16 bytes), pkg_sha256 at +16; record index = ctx fitness id
%macro FITNESS 2
%%r: db %1, 0
    times 16-($-%%r) db 0
    db %2, 0
    times 96-($-%%r) db 0
%endmacro
%define N_FITNESS 7
fitness_table:
    FITNESS "GA.ONEMAX",     "66951bc8b841435147a5ee5655d2c857b5531d196311348738deb2ac7c20dfc8"
    FITNESS "GA.SPHERE",     "16a9dbe9822d6b1c87810e411364f7582aa7776a11062589dee91f45be5ac16c"
    FITNESS "GA.ROSENBROCK", "3190bfb369ac522ddcf027546775169b870d660811911fbc30f863283a173a76"
    FITNESS "GA.RASTRIGIN",  "ab6f2ca106e49260be13052a172c4e5637bdb7da02668a5cb1611982d99b568a"
    FITNESS "GA.ACKLEY",     "8f7f193eede357c9199d9a70e0b05b4c2b8341a8a5fed64513a159d55e9c24e4"
    FITNESS "GA.TSP",        "0e652155388808de0cfa49cfcf63703d583849141440cabcfd413ef522cd4807"
    FITNESS "GA.KNAPSACK",   "7a366ae65181fb27ac4c7fd0d851bafd185d2ad756d3473302f642dd6691a6c6"
s_fault:       db "GA FAULT ", 0
f_magic:       db "MULTIBOOT", 0
f_boot:        db "BOOT DESCRIPTOR", 0
f_seq:         db "RUN SEQUENCE", 0
f_hdr:         db "RUN HEADER", 0
fault_pt:      db "PAGE TABLES (3-4 GiB already mapped)", 0
s_crlf:        db 13, 10, 0
s_run:         db "GA RUN inv=", 0
s_status:      db " status=", 0
s_gens:        db " generations=", 0
s_evals:       db " evaluations=", 0
s_out:         db " out_len=", 0
d_timing:      db "GA TIMING inv=", 0
d_seen:        db " seen=", 0
d_admit:       db " admitted=", 0
d_done:        db " engine_done=", 0
d_pub:         db " published=", 0
d_clk_tsc:     db " clock=tsc", 0
d_clk_kvm:     db " clock=kvmclock ns_seen=", 0
d_ns_admit:    db " ns_admitted=", 0
d_ns_done:     db " ns_engine_done=", 0
d_ns_pub:      db " ns_published=", 0
; response envelope pieces (ABI 1 response: v, gen, inv, status, code, msg, out_off, out_len, out_sha256, steps)
r_v:           db "v=1", 10, "gen=", 0
r_inv:         db 10, "inv=", 0
r_status:      db 10, "status=", 0
r_code:        db 10, "code=", 10, "msg=", 0
r_outoff:      db 10, "out_off=0", 10, "out_len=", 0
r_sha:         db 10, "out_sha256=", 10, "steps=", 0
r_nl:          db 10, 0
st_ok:         db "OK", 0
st_refused:    db "REFUSED", 0
m_completed:   db "GA COMPLETED termination=", 0
m_gens:        db " generations=", 0
m_evals:       db " evaluations=", 0
m_refused:     db "GA REFUSED reason=", 0
m_detail:      db " detail=", 0
m_envelope:    db "GA REFUSED envelope (umi_mail::parse)", 0
m_load:        db "GA REFUSED reason=20 UNSUPPORTED_IN_THIS_RELEASE detail=0 LOAD (external fitness modules are not in this release)", 0
m_entry:       db "GA REFUSED reason=8 INVALID_EXECUTABLE_MODULE detail=0 entry", 0
m_pkg:         db "GA REFUSED reason=8 INVALID_EXECUTABLE_MODULE detail=1 pkg_sha256", 0
reason_names:
    dq n0, n1, n2, n3, n4, n5, n6, n7, n8, n9, n10, n11, n12, n13, n14, n15, n16, n17, n18, n19, n20, n21
n0:  db "OK", 0
n1:  db "UNSUPPORTED_PROTOCOL_VERSION", 0
n2:  db "MISSING_REQUIRED_SLOT", 0
n3:  db "INVALID_CONFIGURATION", 0
n4:  db "INVALID_GENOME_REPRESENTATION", 0
n5:  db "POPULATION_SIZE_OVERFLOW", 0
n6:  db "ARENA_EXHAUSTION", 0
n7:  db "UNSUPPORTED_PROCESSOR_PROFILE", 0
n8:  db "INVALID_EXECUTABLE_MODULE", 0
n9:  db "FITNESS_ABI_MISMATCH", 0
n10: db "FITNESS_EXECUTION_FAILURE", 0
n11: db "INVALID_FITNESS_RESULT", 0
n12: db "CHECKPOINT_INCOMPATIBILITY", 0
n13: db "CHECKPOINT_INTEGRITY_FAILURE", 0
n14: db "MIGRATION_INCOMPATIBILITY", 0
n15: db "GEOGRAPHIC_PLACEMENT_REFUSAL", 0
n16: db "PROVIDER_FAILURE", 0
n17: db "EXECUTION_BUDGET_EXHAUSTION", 0
n18: db "INVALID_SLOT_DIRECTORY", 0
n19: db "OUTPUT_CAPACITY_EXCEEDED", 0
n20: db "UNSUPPORTED_IN_THIS_RELEASE", 0
n21: db "INVALID_REFERENCE_DATA", 0

section .bss
align 64
envbuf:   resb 4096                     ; private copy of the run envelope
respbuf:  resb 4096                     ; response being built
msgbuf:   resb 256
numbuf:   resb 32
invo:     resb 128                      ; ga_invocation
ctx:      resb 128                      ; ga_ctx (tests/host/ga.h)
gen_id:   resq 1
inv_no:   resq 1
t_seen:   resq 2                       ; each stamp: TSC at +0, kvmclock ns at +8 (when kvmclock is on)
t_admit:  resq 2
t_done:   resq 2
t_pub:    resq 2
kvmclock: resq 1                       ; 1 when kvmclock is set up
pvti_ptr: resq 1                       ; the pvclock structure, 32-byte aligned inside pvti_buf
pvti_buf: resb 64
cur_fid:  resq 1
apic_pd_buf: resb 8192                 ; holds one 4 KiB-aligned page directory for the APIC page
          resb (16 - (($ - $$) & 15)) & 15   ; 16-byte alignment for the IDT
idt:      resq 2 * 48                ; vectors 0x20-0x2F present, the rest not
idtr:     resw 1
          resq 1

section .text

%macro STAMP 1                          ; TSC into %1, and kvmclock ns into %1+8 when on (clobbers rax, rdx)
    lfence
    rdtsc
    shl rdx, 32
    or rax, rdx
    mov [%1], rax
    cmp qword [kvmclock], 0
    je %%tsc_only
    call clock_ns
    mov [%1+8], rax
%%tsc_only:
%endmacro

; ---- kvmclock (docs/formats-dev2.md 12): only under KVM, found by CPUID; never touched otherwise ----
clock_init:
    push rbx
    mov qword [kvmclock], 0
    mov eax, 1
    cpuid
    bt ecx, 31                          ; a hypervisor is present
    jnc .off
    mov eax, 0x40000000
    cpuid
    cmp ebx, 'KVMK'                     ; "KVMKVMKVM\0\0\0"
    jne .off
    cmp ecx, 'VMKV'
    jne .off
    cmp edx, 'M'
    jne .off
    cmp eax, 0x40000001
    jb .off
    mov eax, 0x40000001
    cpuid
    bt eax, 3                           ; KVM_FEATURE_CLOCKSOURCE2
    jnc .off
    lea rax, [pvti_buf+31]
    and rax, -32                        ; 32 bytes, 32-byte aligned: never crosses a page
    mov [pvti_ptr], rax
    or rax, 1                           ; enable
    mov rdx, rax
    shr rdx, 32
    mov ecx, 0x4B564D01                 ; MSR_KVM_SYSTEM_TIME_NEW
    wrmsr                               ; KVM fills the structure before the guest runs again
    mov rax, [pvti_ptr]
    cmp dword [rax+24], 0               ; tsc_to_system_mul: zero means not filled
    je .off
    mov qword [kvmclock], 1
.off:
    pop rbx
    ret

; clock_ns: rax = kvmclock nanoseconds (pvclock read, version-checked); clobbers rdx only
clock_ns:
    push rcx
    push rsi
    push rdi
    mov rsi, [pvti_ptr]
.retry:
    mov edi, [rsi]                      ; version: odd while KVM is writing
    test edi, 1
    jnz .retry
    lfence
    rdtsc
    shl rdx, 32
    or rax, rdx
    sub rax, [rsi+8]                    ; - tsc_timestamp
    movsx ecx, byte [rsi+28]            ; tsc_shift
    test ecx, ecx
    js .right
    shl rax, cl
    jmp .scale
.right:
    neg ecx
    shr rax, cl
.scale:
    mov ecx, [rsi+24]                   ; tsc_to_system_mul (32.32 fixed point)
    mul rcx
    shrd rax, rdx, 32
    add rax, [rsi+16]                   ; + system_time
    lfence
    cmp edi, [rsi]
    jne .retry
    pop rdi
    pop rsi
    pop rcx
    ret

; ---- the wait timer: IDT, 8259 PIC, 8254 PIT (docs/formats-dev2.md 10) ----
%macro OUTB 2
    mov al, %2
    out %1, al
%endmacro
timer_init:
    lea rdi, [idt]
    xor eax, eax
    mov ecx, 2 * 48
    rep stosq
    mov ecx, 0x20
.gate:
    lea rax, [irq_other]
    cmp ecx, 0x20
    jne .g2
    lea rax, [irq_timer]
.g2:
    mov rdx, rcx
    shl rdx, 4
    lea rdi, [idt]
    add rdi, rdx
    mov [rdi], ax                       ; offset 15:0
    mov word [rdi+2], 0x08              ; boot.S's 64-bit code segment
    mov word [rdi+4], 0x8E00            ; present, DPL 0, interrupt gate (IF cleared on entry)
    shr rax, 16
    mov [rdi+6], ax
    shr rax, 16
    mov [rdi+8], eax
    inc ecx
    cmp ecx, 0x30
    jb .gate
    mov word [idtr], 48 * 16 - 1
    lea rax, [idt]
    mov [idtr+2], rax
    lidt [idtr]
    OUTB 0x20, 0x11                     ; 8259 ICW1, both controllers
    OUTB 0xA0, 0x11
    OUTB 0x21, 0x20                     ; ICW2: master IRQs on 0x20-0x27
    OUTB 0xA1, 0x28                     ;       slave on 0x28-0x2F
    OUTB 0x21, 0x04                     ; ICW3
    OUTB 0xA1, 0x02
    OUTB 0x21, 0x01                     ; ICW4: 8086 mode
    OUTB 0xA1, 0x01
    OUTB 0x21, 0xFE                     ; mask every line but IRQ0
    OUTB 0xA1, 0xFF
    call lapic_extint
    OUTB 0x43, 0x34                     ; 8254 channel 0, lo/hi, mode 2
    OUTB 0x40, 0xA9                     ; divisor 1193 = 0x04A9: about 1 kHz
    OUTB 0x40, 0x04
    ret
; lapic_extint: route the 8259's INTR through the local APIC.  Muse's µMI BIOS leaves the local APIC as reset left
; it: enabled in IA32_APIC_BASE, software-disabled, every LVT masked.  SeaBIOS would have set LINT0 to ExtINT; without
; that the 8259's interrupts never reach the CPU (QEMU 8.2 TCG delivers PIC interrupts through LINT0 whenever an
; APIC exists; KVM refuses an unmasked LVT write while the APIC is software-disabled).  So: map the APIC page
; (0xFEE00000, 2 MiB, uncached, in the 3-4 GiB slot boot.S leaves empty), enable it with spurious vector 0x2F
; (an IRET-only gate), and set LINT0 to ExtINT, unmasked.
%define LAPIC       0xFEE00000
lapic_extint:
    mov rax, cr3
    mov rdx, 0x000FFFFFFFFFF000
    and rax, rdx                        ; PML4 (identity-mapped, below 1 GiB)
    mov rcx, [rax]
    and rcx, rdx                        ; PDPT of the first 512 GiB
    lea rsi, [fault_pt]
    test qword [rcx+3*8], 1
    jnz fault                           ; 3-4 GiB already mapped: not the boot.S this shell was built for
    lea rdi, [apic_pd_buf+4095]
    and rdi, -4096                      ; a 4 KiB-aligned page directory inside the buffer
    push rdi
    push rcx
    xor eax, eax
    mov ecx, 512
    rep stosq
    pop rcx
    pop rdi
    mov rax, LAPIC | 0x9B               ; 2 MiB page: present, writable, write-through, uncached
    mov [rdi+((LAPIC >> 21) & 511)*8], rax
    or rdi, 3                           ; present, writable
    mov [rcx+3*8], rdi
    mov rax, cr3
    mov cr3, rax                        ; flush
    mov rdi, LAPIC
    mov dword [rdi+0xF0], 0x12F         ; spurious-interrupt vector register: software-enable, vector 0x2F
    mov dword [rdi+0x350], 0x700        ; LVT LINT0: ExtINT, unmasked
    ret

irq_timer:
    push rax
    mov al, 0x20                        ; non-specific EOI
    out 0x20, al
    pop rax
    iretq
irq_other:                              ; masked lines; a spurious IRQ7 needs no EOI
    iretq

; ---- serial COM1 ----
outb:                                   ; dx port, al value
    out dx, al
    ret
serial_init:
    mov dx, 0x3f9
    xor al, al
    out dx, al
    mov dx, 0x3fb
    mov al, 0x80
    out dx, al
    mov dx, 0x3f8
    mov al, 1
    out dx, al
    mov dx, 0x3f9
    xor al, al
    out dx, al
    mov dx, 0x3fb
    mov al, 3
    out dx, al
    mov dx, 0x3fa
    mov al, 0xc7
    out dx, al
    mov dx, 0x3fc
    mov al, 0x0b
    out dx, al
    ret
; say: rsi = NUL-terminated text
say:
.c:
    mov al, [rsi]
    test al, al
    jz .d
.w:
    mov dx, 0x3fd
    in al, dx
    test al, 0x20
    jz .w
    mov al, [rsi]
    mov dx, 0x3f8
    out dx, al
    inc rsi
    jmp .c
.d:
    ret
; decimal: rax -> NUL-terminated text at numbuf; rsi = it
decimal:
    lea rdi, [numbuf+31]
    mov byte [rdi], 0
    mov rcx, 10
.d:
    xor edx, edx
    div rcx
    add dl, '0'
    dec rdi
    mov [rdi], dl
    test rax, rax
    jnz .d
    mov rsi, rdi
    ret
say_num:                                ; rax
    call decimal
    jmp say

; append: r12 = cursor; rsi = text.  append_num: rax.
append:
.c:
    mov al, [rsi]
    test al, al
    jz .d
    mov [r12], al
    inc r12
    inc rsi
    jmp .c
.d:
    ret
append_num:
    call decimal
    jmp append

; fault: rsi = what.  Latched: no completion is published; the parent's deadline and fence own recovery.
fault:
    push rsi
    lea rsi, [s_fault]
    call say
    pop rsi
    call say
    lea rsi, [s_crlf]
    call say
.halt:
    cli
    hlt
    jmp .halt

; freestanding memset/memcpy, in case the compiler asks for them
memset:
    mov r8, rdi
    mov eax, esi
    mov rcx, rdx
    rep stosb
    mov rax, r8
    ret
memcpy:
    mov rax, rdi
    mov rcx, rdx
    rep movsb
    ret

; streq: rsi (len rcx) == NUL-terminated rdi ?  -> eax 1/0
streq:
    xor edx, edx
.c:
    cmp rdx, rcx
    je .end
    mov al, [rdi+rdx]
    test al, al
    jz .no
    cmp al, [rsi+rdx]
    jne .no
    inc rdx
    jmp .c
.end:
    cmp byte [rdi+rdx], 0
    jne .no
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; ---------------------------------------------------------------------------------------------------------------------
kernel_main:                            ; edi = Multiboot magic (from boot.S)
    mov r15d, edi
    call serial_init
    lea rsi, [s_hello]
    call say
    lea rsi, [f_magic]
    cmp r15d, 0x2badb002
    jne fault
    ; ---- the boot descriptor the parent wrote at DOWN+0 ----
    mov rbx, DOWN
    lea rdi, [boot_prefix]
    xor ecx, ecx
.bp:
    mov al, [rdi+rcx]
    test al, al
    jz .bp_done
    cmp al, [rbx+rcx]
    jne .bad_boot
    inc rcx
    jmp .bp
.bp_done:
    ; canonical decimal, nonzero, no leading zero, LF-terminated, at most 19 digits
    xor eax, eax
    xor r8d, r8d                        ; digits
    cmp byte [rbx+rcx], '0'
    je .bad_boot
.gd:
    movzx edx, byte [rbx+rcx]
    cmp dl, 10
    je .gdone
    sub edx, '0'
    cmp edx, 9
    ja .bad_boot
    inc r8d
    cmp r8d, 19
    ja .bad_boot
    imul rax, rax, 10
    add rax, rdx
    inc rcx
    jmp .gd
.gdone:
    test r8d, r8d
    jz .bad_boot
    test rax, rax
    jz .bad_boot
    mov [gen_id], rax
    call timer_init                     ; before readiness: the readiness line says wait=hlt
    call clock_init
    ; ---- readiness in UP+0 ----
    mov r12, UP
    lea rsi, [s_ready1]
    call append
    mov rax, [gen_id]
    call append_num
    lea rsi, [s_ready2]
    call append
    mov byte [r12], 0
    lea rsi, [s_gaready]
    call say
    mov rax, [gen_id]
    call say_num
    lea rsi, [s_crlf]
    call say
    mov qword [inv_no], 1
; ---- the run loop: one invocation at a time, in sequence ----
.next_run:
    mov rbx, DOWN + 0x1000
.wait:
    mov rax, [rbx]
    cmp rax, [inv_no]
    je .published
    mov rcx, [inv_no]
    dec rcx
    cmp rax, rcx                        ; still the previous one (or 0 before the first)
    jne .bad_seq
    sti                                 ; the STI shadow puts HLT before any interrupt
    hlt
    cli                                 ; the job runs with interrupts off
    jmp .wait
.published:
    STAMP t_seen
    ; header: generation, invocation, length 1..4096, op/status zero, reserved zero
    mov rax, [rbx+8]
    cmp rax, [gen_id]
    jne .bad_hdr
    mov rax, [rbx+16]
    cmp rax, [inv_no]
    jne .bad_hdr
    mov r13d, [rbx+24]                  ; length, read once
    test r13d, r13d
    jz .bad_hdr
    cmp r13d, 4096
    ja .bad_hdr
    cmp dword [rbx+28], 0
    jne .bad_hdr
    mov ecx, 32
.rsv:
    cmp byte [rbx+rcx], 0
    jne .bad_hdr
    inc ecx
    cmp ecx, 64
    jb .rsv
    ; private copy of the envelope, then parse it
    mov rsi, DOWN + 0x2000
    lea rdi, [envbuf]
    mov ecx, r13d
    rep movsb
    lea rdi, [envbuf]
    mov esi, r13d
    mov rdx, [gen_id]
    mov rcx, [inv_no]
    mov r8, BULK_CAP
    lea r9, [invo]
    call ga_envelope_parse
    lea r14, [m_envelope]
    test eax, eax
    jz .guest_refuse
    lea r14, [m_load]
    cmp dword [invo+IV_OP], 1
    jne .guest_refuse
    lea r14, [m_entry]                  ; the entry names a built-in fitness function ...
    mov qword [cur_fid], 0
.fit:
    mov rsi, [invo+IV_ENTRY]
    mov rcx, [invo+IV_ENTRYN]
    imul rdi, [cur_fid], 96
    lea rax, [fitness_table]
    add rdi, rax
    call streq
    test eax, eax
    jnz .fit_found
    inc qword [cur_fid]
    cmp qword [cur_fid], N_FITNESS
    jb .fit
    jmp .guest_refuse
.fit_found:
    lea r14, [m_pkg]                    ; ... and pkg_sha256 is that function's identity
    mov rsi, [invo+IV_PKG]
    mov rcx, [invo+IV_PKGN]
    imul rdi, [cur_fid], 96
    lea rax, [fitness_table+16]
    add rdi, rax
    call streq
    test eax, eax
    jz .guest_refuse
    ; ---- the engine ----
    STAMP t_admit
    lea rdi, [ctx]
    mov rax, DOWN + BULK
    add rax, [invo+IV_OFF]
    mov [rdi+0], rax
    mov rax, [invo+IV_LEN]
    mov [rdi+8], rax
    mov qword [rdi+16], ARENA
    mov qword [rdi+24], ARENA_LEN
    mov rax, UP + BULK
    mov [rdi+32], rax
    mov qword [rdi+40], BULK_CAP
    mov rax, [invo+IV_JOB]
    mov [rdi+56], rax
    mov rax, [invo+IV_JOBN]
    mov [rdi+64], rax
    mov eax, [cur_fid]
    mov [rdi+100], eax                  ; ctx fitness id
    call ga_run
    push rax
    STAMP t_done
    pop rax
    lea r12, [msgbuf]
    test eax, eax
    jnz .engine_refused
    lea rsi, [m_completed]
    call append
    mov eax, [ctx+96]
    call append_num
    lea rsi, [m_gens]
    call append
    mov rax, [ctx+72]
    call append_num
    lea rsi, [m_evals]
    call append
    mov rax, [ctx+80]
    call append_num
    mov byte [r12], 0
    lea r14, [st_ok]
    mov r13, [ctx+48]                   ; out_len
    mov r15, [ctx+72]                   ; steps = generations
    jmp .respond
.engine_refused:
    mov ebx, eax
    lea rsi, [m_refused]
    call append
    mov eax, ebx
    call append_num
    mov byte [r12], ' '
    inc r12
    mov eax, ebx
    cmp eax, 21                         ; the last reason with a name (INVALID_REFERENCE_DATA, dev2)
    ja .noname
    lea rcx, [reason_names]
    mov rsi, [rcx+rax*8]
    call append
.noname:
    lea rsi, [m_detail]
    call append
    mov eax, [ctx+92]
    call append_num
    mov byte [r12], 0
    lea r14, [st_refused]
    xor r13d, r13d
    xor r15d, r15d
    jmp .respond
.guest_refuse:                          ; r14 = message; clear Bulk OUT ourselves
    STAMP t_admit
    STAMP t_done
    mov rdi, UP + BULK
    mov rcx, BULK_CAP / 8
    xor eax, eax
    rep stosq
    mov rsi, r14
    lea rdi, [msgbuf]
.cpm:
    mov al, [rsi]
    mov [rdi], al
    inc rsi
    inc rdi
    test al, al
    jnz .cpm
    lea r14, [st_refused]
    xor r13d, r13d
    xor r15d, r15d
.respond:
    ; r14 status text, msgbuf message, r13 out_len, r15 steps
    lea r12, [respbuf]
    lea rsi, [r_v]
    call append
    mov rax, [gen_id]
    call append_num
    lea rsi, [r_inv]
    call append
    mov rax, [inv_no]
    call append_num
    lea rsi, [r_status]
    call append
    mov rsi, r14
    call append
    lea rsi, [r_code]
    call append
    lea rsi, [msgbuf]
    call append
    lea rsi, [r_outoff]
    call append
    mov rax, r13
    call append_num
    lea rsi, [r_sha]
    call append
    mov rax, r15
    call append_num
    lea rsi, [r_nl]
    call append
    lea rax, [respbuf]
    mov rbx, r12
    sub rbx, rax                        ; response length
    ; UP: response envelope, then the header, the sequence word last
    lea rsi, [respbuf]
    mov rdi, UP + 0x2000
    mov rcx, rbx
    rep movsb
    mov rdi, UP + 0x1000
    mov [rdi+24], ebx
    mov dword [rdi+28], 0
    mov rax, [gen_id]
    mov [rdi+8], rax
    mov rax, [inv_no]
    mov [rdi+16], rax
    STAMP t_pub
    ; diagnostics line at UP+0x800 (rdi and the response length survive: append uses r12, rsi, al)
    push rdi
    mov r12, UP + 0x800
    lea rsi, [d_timing]
    call append
    mov rax, [inv_no]
    call append_num
    lea rsi, [d_seen]
    call append
    mov rax, [t_seen]
    call append_num
    lea rsi, [d_admit]
    call append
    mov rax, [t_admit]
    call append_num
    lea rsi, [d_done]
    call append
    mov rax, [t_done]
    call append_num
    lea rsi, [d_pub]
    call append
    mov rax, [t_pub]
    call append_num
    lea rsi, [d_clk_tsc]
    cmp qword [kvmclock], 0
    je .clk_done
    lea rsi, [d_clk_kvm]
    call append
    mov rax, [t_seen+8]
    call append_num
    lea rsi, [d_ns_admit]
    call append
    mov rax, [t_admit+8]
    call append_num
    lea rsi, [d_ns_done]
    call append
    mov rax, [t_done+8]
    call append_num
    lea rsi, [d_ns_pub]
    call append
    mov rax, [t_pub+8]
    call append_num
    jmp .clk_end
.clk_done:
    call append
.clk_end:
    mov byte [r12], 10
    mov byte [r12+1], 0
    pop rdi
    mov rax, [inv_no]
    sfence
    mov [rdi], rax                      ; completion sequence = invocation
    ; console
    lea rsi, [s_run]
    call say
    mov rax, [inv_no]
    call say_num
    lea rsi, [s_status]
    call say
    mov rsi, r14
    call say
    lea rsi, [s_out]
    call say
    mov rax, r13
    call say_num
    lea rsi, [s_gens]
    call say
    mov rax, r15
    call say_num
    lea rsi, [s_crlf]
    call say
    inc qword [inv_no]
    jmp .next_run
.bad_boot:
    lea rsi, [f_boot]
    jmp fault
.bad_seq:
    lea rsi, [f_seq]
    jmp fault
.bad_hdr:
    lea rsi, [f_hdr]
    jmp fault

section .note.GNU-stack noalloc noexec nowrite progbits

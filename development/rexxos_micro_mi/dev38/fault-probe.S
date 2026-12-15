/* Diagnostic only. Normalize exception frames, log vector/error/RIP/CR2.
   No heap, no C calls, no guest stdout. No recovery from fault. */
.section .text,"ax",@progbits
.code64
.macro NOERR n
.global umi_fault_\n
umi_fault_\n:
    pushq $0
    pushq $\n
    jmp fault_common
.endm
.macro ERR n
.global umi_fault_\n
umi_fault_\n:
    pushq $\n
    jmp fault_common
.endm
NOERR 0
NOERR 6
NOERR 7
ERR 8
ERR 10
ERR 11
ERR 12
ERR 13
ERR 14
NOERR 16
ERR 17
NOERR 19
fault_common:
    cli
    cld
    lea fault_label(%rip),%rsi
    call emit
    mov 0(%rsp),%r8
    call hex
    mov $32,%al
    outb %al,$0xe9
    mov 8(%rsp),%r8
    call hex
    mov $32,%al
    outb %al,$0xe9
    mov 16(%rsp),%r8
    call hex
    mov $32,%al
    outb %al,$0xe9
    mov %cr2,%r8
    call hex
    mov $10,%al
    outb %al,$0xe9
    mov (%rsp),%eax
    add $0x30,%eax
    outl %eax,$0xf4
1:  hlt
    jmp 1b
emit:
    lodsb
    test %al,%al
    jz 2f
    outb %al,$0xe9
    jmp emit
2:  ret
hex:
    mov $16,%ecx
3:  rol $4,%r8
    mov %r8b,%al
    and $15,%al
    cmp $9,%al
    jbe 4f
    add $39,%al
4:  add $48,%al
    outb %al,$0xe9
    loop 3b
    ret
.section .rodata
fault_label: .asciz "FAULT vector error rip cr2: "
.section .note.GNU-stack,"",@progbits

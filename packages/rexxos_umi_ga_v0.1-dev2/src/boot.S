/* Multiboot 1 entry, 32-bit boot to 64-bit freestanding C++.  ChatGPT's boot.S (umi_shared_image v0.1-dev1), with one
   change by Claude (Opus 5.5), 13 Dec 2026, for the ABI 2 mailbox witness: the 1 GiB at 4 GiB is identity-mapped too
   (PDPT entry 4 -> pd2), where QEMU puts pc-dimm memory. */
.section .multiboot,"a",@progbits
.align 4
.long 0x1badb002, 0x00000003, -(0x1badb002+0x00000003)
.section .text.boot,"ax",@progbits
.code32
.global _start
_start:
    cli
    cld
    mov $stack_top, %esp
    mov %eax, %esi
    mov %ebx, %edi
    /* Multiboot does not promise zeroed registers or GDT. */
    lgdt gdt_ptr
    mov $0x10, %ax
    mov %ax, %ds
    mov %ax, %es
    mov %ax, %ss
    /* Explicitly clear all page-table pages. */
    push %edi
    mov $pml4, %edi
    xor %eax, %eax
    mov $(4*4096/4), %ecx
    rep stosl
    pop %edi
    mov $(pdpt+3), %eax
    mov %eax, pml4
    mov $(pd+3), %eax
    mov %eax, pdpt
    mov $(pd2+3), %eax
    mov %eax, pdpt+32
    mov $pd, %ebx
    mov $0x83, %eax
    mov $512, %ecx
1:  mov %eax, (%ebx)
    add $0x200000, %eax
    add $8, %ebx
    loop 1b
    mov $pd2, %ebx                  /* 4 GiB to 5 GiB: low word 0x83 + offset, high word 1 */
    mov $0x83, %eax
    mov $512, %ecx
3:  mov %eax, (%ebx)
    movl $1, 4(%ebx)
    add $0x200000, %eax
    add $8, %ebx
    loop 3b
    mov %cr4, %eax
    or $0x20, %eax
    mov %eax, %cr4
    mov $pml4, %eax
    mov %eax, %cr3
    mov $0xc0000080, %ecx
    rdmsr
    or $0x100, %eax
    wrmsr
    mov %cr0, %eax
    or $0x80000000, %eax
    mov %eax, %cr0
    ljmp $0x08, $long_entry
.code64
long_entry:
    mov $0x10, %ax
    mov %ax, %ds
    mov %ax, %es
    mov %ax, %ss
    xor %eax, %eax
    mov %ax, %fs
    mov %ax, %gs
    /* Long mode guarantees SSE2 on supported x86-64 CPUs. Enable
       x87 and SSE before executing any compiler-generated FP code. */
    mov %cr0, %rax
    and $~0xc, %rax                 /* clear EM and TS */
    or $0x22, %rax                  /* set MP and NE */
    mov %rax, %cr0
    mov %cr4, %rax
    or $0x600, %rax                 /* OSFXSR and OSXMMEXCPT */
    mov %rax, %cr4
    fninit
    ldmxcsr default_mxcsr(%rip)
    mov $stack_top, %rsp
    xor %ebp, %ebp
    /* SysV ABI: magic first, boot info second. */
    mov %edi, %edx
    mov %esi, %edi
    mov %edx, %esi
    call kernel_main
2:  cli
    hlt
    jmp 2b
.section .rodata
.align 4
default_mxcsr: .long 0x1f80
.align 8
gdt:
    .quad 0, 0x00af9a000000ffff, 0x00cf92000000ffff
gdt_end:
gdt_ptr:
    .word gdt_end-gdt-1
    .long gdt
.section .bss,"aw",@nobits
.align 4096
pml4: .skip 4096
pdpt: .skip 4096
pd: .skip 4096
pd2: .skip 4096
.align 16
.global stack_bottom, stack_top
stack_bottom: .skip 524288
stack_top:
.section .note.GNU-stack,"",@progbits

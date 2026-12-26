.section .multiboot,"a",@progbits
.align 4
.long 0x1badb002, 0x00000003, -(0x1badb002+0x00000003)
.section .text.boot,"ax",@progbits
.code32
.global _start
_start:
 cli
 cld
 mov $0x90000,%esp
 mov %eax,%esi
 lgdt gdt_ptr
 mov $0x10,%ax
 mov %ax,%ds
 mov %ax,%es
 mov %ax,%ss
 mov $pml4,%edi
 xor %eax,%eax
 mov $(5*4096/4),%ecx
 rep stosl
 mov $(pdpt+3),%eax
 mov %eax,pml4
 mov $(pd+3),%eax
 mov %eax,pdpt
 mov $(pd4+3),%eax
 mov %eax,pdpt+32
 mov $(pd3+3),%eax
 mov %eax,pdpt+24
 mov $pd3,%ebx
 mov $0xc0000083,%eax
 mov $512,%ecx
4: mov %eax,(%ebx)
 movl $0,4(%ebx)
 add $0x200000,%eax
 add $8,%ebx
 loop 4b
 mov $pd4,%ebx
 mov $0x83,%eax
 mov $512,%ecx
3: mov %eax,(%ebx)
 movl $1,4(%ebx)
 add $0x200000,%eax
 add $8,%ebx
 loop 3b
 mov $pd,%ebx
 mov $0x83,%eax
 mov $512,%ecx
1: mov %eax,(%ebx)
 add $0x200000,%eax
 add $8,%ebx
 loop 1b
 mov %cr4,%eax
 or $0x620,%eax
 mov %eax,%cr4
 mov $pml4,%eax
 mov %eax,%cr3
 mov $0xc0000080,%ecx
 rdmsr
 or $0x100,%eax
 wrmsr
 mov %cr0,%eax
 and $0xfffffffb,%eax
 or $0x80000002,%eax
 mov %eax,%cr0
 ljmp $0x08,$long_entry
.code64
long_entry:
 mov $0x10,%ax
 mov %ax,%ds
 mov %ax,%es
 mov %ax,%ss
 xor %eax,%eax
 mov %ax,%fs
 mov %ax,%gs
 mov $main_stack_top,%rsp /* dev50: JS_MAX stack buffers */
 mov %esi,%edi
 call guest_main
2: cli
 hlt
 jmp 2b
.align 8
gdt:
 .quad 0
 .quad 0x00af9a000000ffff
 .quad 0x00cf92000000ffff
gdt_ptr:
 .word gdt_ptr-gdt-1
 .long gdt
.section .bss
.align 4096
pml4: .skip 4096
pdpt: .skip 4096
pd: .skip 4096
pd4: .skip 4096
pd3: .skip 4096
.align 4096
main_stack: .skip 2097152
main_stack_top:
.section .text
.code64
.global ctx_switch
ctx_switch:
 push %rbx
 push %rbp
 push %r12
 push %r13
 push %r14
 push %r15
 mov %rsp,(%rdi)
 mov %rsi,%rsp
 pop %r15
 pop %r14
 pop %r13
 pop %r12
 pop %rbp
 pop %rbx
 ret
.section .text
.global irq0_handler
irq0_handler:
 push %rax
 mov $0x20,%al
 out %al,$0x20
 mov $0xfee000b0,%eax
 movl $0,(%rax)
 pop %rax
 iretq

.section .note.GNU-stack,"",@progbits

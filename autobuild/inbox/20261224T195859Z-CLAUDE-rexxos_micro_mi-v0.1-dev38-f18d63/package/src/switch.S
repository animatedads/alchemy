/* SysV x86-64 cooperative context switch, x87 and SSE state; no AVX. */
.section .text,"ax",@progbits
.global umi_switch
.type umi_switch,@function
umi_switch:
    push %rbp
    push %rbx
    push %r12
    push %r13
    push %r14
    push %r15
    fxsave64 (%rdx)
    fxrstor64 (%rcx)
    mov %rsp,(%rdi)
    mov %rsi,%rsp
    pop %r15
    pop %r14
    pop %r13
    pop %r12
    pop %rbx
    pop %rbp
    ret
.size umi_switch,.-umi_switch
.section .note.GNU-stack,"",@progbits

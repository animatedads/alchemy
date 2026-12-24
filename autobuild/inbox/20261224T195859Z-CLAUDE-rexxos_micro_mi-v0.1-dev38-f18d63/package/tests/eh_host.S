/* Linux is used only to map the static ELF and return a process exit code.
   No libc, Linux TLS, or dynamic loader is used by the probe. */
.global _start
.section .text.boot,"ax",@progbits
_start:
    lea stack_top(%rip),%rsp
    xor %ebp,%ebp
    call eh_host_main
    mov %eax,%edi
    mov $60,%eax
    syscall
    ud2
.section .bss,"aw",@nobits
.align 16
.global stack_bottom,stack_top
stack_bottom: .skip 524288
stack_top:
.section .note.GNU-stack,"",@progbits

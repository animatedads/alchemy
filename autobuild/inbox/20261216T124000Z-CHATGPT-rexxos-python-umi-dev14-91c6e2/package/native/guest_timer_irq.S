/* BIOS3 single-vCPU IRQ handlers: no allocation, no C stack call, no SSE. */
.text
.code64
.global pyumi_timer_irq
pyumi_timer_irq:
 push %rax
 incq pyumi_irq_ticks(%rip)
 mov $0x20,%al
 outb %al,$0x20
 pop %rax
 iretq
.global pyumi_spurious_master
pyumi_spurious_master:
 iretq
.global pyumi_spurious_slave
pyumi_spurious_slave:
 push %rax
 mov $0x20,%al
 outb %al,$0x20
 pop %rax
 iretq
.global pyumi_unexpected_irq
pyumi_unexpected_irq:
 cli
 mov $'!',%al
 outb %al,$0xe9
 mov $26,%eax
 outl %eax,$0xf4
1: hlt
 jmp 1b
.section .note.GNU-stack,"",@progbits

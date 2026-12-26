/* uMI BIOS 4 candidate: minimal firmware for qemu-umi. No legacy services.
   Copies itself to low RAM, enters protected mode there, jumps to
   preloaded guest Multiboot entry. Architecture: Tom Dyer.
   Written by Muse (Muse Spark 1.3). */
    .code16
    .section .text
    .globl _start
_start:
    cli
    movw $0xe9, %dx
    movb $0x42, %al
    outb %al, %dx
    xorw %ax, %ax
    movw %ax, %es
    movw %ax, %ss
    movw $0x7c00, %sp
    inb $0x92, %al
    orb $2, %al
    andb $0xfe, %al
    outb %al, $0x92
    /* copy 512 bytes ROM -> 0x7c00 */
    movw $0xf000, %ax
    movw %ax, %ds
    xorw %si, %si
    movw $0x7c00, %di
    movw $512, %cx
    cld
    rep movsb
    ljmp $0, $(0x7c00 + ram_entry)
ram_entry:
    movw $0xe9, %dx
    movb $0x52, %al
    outb %al, %dx
    xorw %ax, %ax
    movw %ax, %ds
    /* patch GDT base in RAM descriptor */
    movl $(0x7c00 + gdt), %eax
    movl %eax, (0x7c00 + gdt_desc + 2)
    .byte 0x66
    lgdt (0x7c00 + gdt_desc)
    movb $0x47, %al
    outb %al, %dx
    movl %cr0, %eax
    orl $1, %eax
    movl %eax, %cr0
    movb $0x43, %al
    outb %al, %dx
    .byte 0x66, 0xea
    .long 0x7c00 + pm_entry
    .word 0x08
    .code32
pm_entry:
    movw $0xe9, %dx
    movb $0x50, %al
    outb %al, %dx
    movw $0x10, %ax
    movw %ax, %ds
    movw %ax, %es
    movw %ax, %ss
    movw %ax, %fs
    movw %ax, %gs
    movl $0x90000, %esp
    /* BIOS 4 (Claude REQ-00012089): route 8259 interrupts through the
       local APIC, as SeaBIOS does. Reset leaves every LVT masked, and
       with a LAPIC present QEMU delivers PIC interrupts only via
       LINT0, so BIOS 3 guests never saw an 8259 tick. Flat segments,
       no paging yet, so 0xFEE00000 is directly addressable. */
    movl $1, %eax
    cpuid
    testl $(1 << 9), %edx      /* APIC present? */
    jz 1f
    movl $0x12f, 0xfee000f0    /* SVR: APIC software enable, vector 0x2f */
    movl $0x700, 0xfee00350    /* LVT LINT0 = ExtINT, unmasked */
1:
    movl $0x2badb002, %eax
    movl $(0x7c00 + mbinfo), %ebx
    movl $0x400010, %edx
    jmp *%edx
    .align 8
gdt:
    .quad 0
    .quad 0x00cf9a000000ffff
    .quad 0x00cf92000000ffff
gdt_desc:
    .word gdt_desc - gdt - 1
    .long 0
mbinfo: .long 0x1, 0x28000, 0x0
    .fill 64,1,0
    .section .reset, "a"
    .code16
    ljmp $0xf000, $0

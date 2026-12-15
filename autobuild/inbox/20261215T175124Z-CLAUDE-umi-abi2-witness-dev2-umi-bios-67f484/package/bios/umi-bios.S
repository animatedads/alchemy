/* uMI BIOS: minimal firmware for qemu-umi. No legacy services.
   Preloaded guest already in RAM; jump to its Multiboot entry in
   protected mode with EAX=magic, EBX=minimal info block.
   Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3). */
    .code16
    .section .text
    .globl _start
_start:
    cli
    movw $0xe9, %dx
    movb $0x42, %al
    outb %al, %dx
    xorw %ax, %ax
    movw %ax, %ds
    movw %ax, %es
    movw %ax, %ss
    movw $0x7c00, %sp
    /* A20 via port 0x92 */
    inb $0x92, %al
    orb $2, %al
    andb $0xfe, %al
    outb %al, $0x92
    /* load GDT (in ROM, physical address via CS=0xf000 base trick:
       reset CS base is 0xffff0000; our code runs at offset in ROM.
       Use lgdt with linear address computed from 0xffff0000+offset) */
    .byte 0x66
    lgdt %cs:gdt_desc
    movb $0x47, %al
    outb %al, %dx
    movl %cr0, %eax
    orl $1, %eax
    movl %eax, %cr0
    movb $0x43, %al
    outb %al, %dx
    .byte 0x66, 0xea
    .long 0xffff0000 + pm_entry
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
    movl $0x2badb002, %eax
    movl $(0xffff0000 + mbinfo), %ebx
    movl $0x400010, %edx
    jmp *%edx
    .align 8
gdt:
    .quad 0
    .quad 0x00cf9a000000ffff  /* flat code */
    .quad 0x00cf92000000ffff  /* flat data */
gdt_desc:
    .word gdt_desc - gdt - 1
    .long 0xffff0000 + gdt
    .align 4
entry_addr: .long 0x400010
mbinfo: .long 0x1, 0x28000, 0x0  /* flags=mem, mem_lower, mem_upper placeholder */
    .fill 64,1,0
    .section .reset, "a"
    .code16
    ljmp $0xf000, $0

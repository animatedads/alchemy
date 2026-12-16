/* Architecture: Tom Dyer. BIOS3 commissioning transport, not CPython. */
.section .boot,"ax"
.code32
.space 16
.global _start
_start:
 cli
 cld
 mov %eax,%esi
 mov $0x90000,%esp
 mov $pml4,%edi
 xor %eax,%eax
 mov $(7*4096/4),%ecx
 rep stosl
 mov $pdpt,%eax
 or $3,%eax
 mov %eax,pml4
 mov $pd0,%eax
 or $3,%eax
 mov %eax,pdpt
 mov $pd1,%eax
 or $3,%eax
 mov %eax,pdpt+8
 mov $pd2,%eax
 or $3,%eax
 mov %eax,pdpt+16
 mov $pd3,%eax
 or $3,%eax
 mov %eax,pdpt+24
 mov $pd4,%eax
 or $3,%eax
 mov %eax,pdpt+32
 mov $pd0,%edi
 mov $0x83,%eax
 xor %edx,%edx
 mov $2560,%ecx
1: mov %eax,(%edi)
 mov %edx,4(%edi)
 add $8,%edi
 add $0x200000,%eax
 adc $0,%edx
 loop 1b
 /* DOWN is guest read-only in page tables as well as QEMU ROM. */
 andl $~2,pd4
 andl $~2,pd4+8
 andl $~2,pd4+16
 andl $~2,pd4+24
 andl $~2,pd4+32
 andl $~2,pd4+40
 andl $~2,pd4+48
 andl $~2,pd4+56
#ifdef PYUMI_ROM1
 /* Two parent-provisioned ROM1 images start R/NX. No execution before admission. */
 .set rompage,16
 .rept 2
 andl $~2,pd4+rompage*8
 orl $0x80000000,pd4+rompage*8+4
 .set rompage,rompage+1
 .endr
 .set bankpage,0
 .rept 16
 orl $0x80000000,pd4+bankpage*8+4
 .set bankpage,bankpage+1
 .endr
#endif
#ifdef PYUMI_ROM2
 /* Independent ROM2 profile; no execution from external banks before admission. */
 .set bankpage,0
 .rept 18
 orl $0x80000000,pd4+bankpage*8+4
 .set bankpage,bankpage+1
 .endr
 andl $~2,pd4+16*8
 andl $~2,pd4+17*8
 orl $0x80000000,pd4+24*8+4
#ifdef PYUMI_ROM2_GRAPH
 /* Independent provider immutable text/const and private state. */
 andl $~2,pd4+18*8
 andl $~2,pd4+19*8
 orl $0x80000000,pd4+18*8+4
 orl $0x80000000,pd4+19*8+4
 orl $0x80000000,pd4+25*8+4
#endif
#endif
#ifdef EXTERNAL_EXPAT
 /* ROM2 witness: text R/X, constants R/NX; per-generation state RW/NX. */
 andl $~2,pd4+16*8
 andl $~2,pd4+17*8
 orl $0x80000000,pd4+17*8+4
 .set bankpage,0
 .rept 16
 orl $0x80000000,pd4+bankpage*8+4
 .set bankpage,bankpage+1
 .endr
 .set datapage,24
 .rept 4
 orl $0x80000000,pd4+datapage*8+4
 .set datapage,datapage+1
 .endr
#endif
 lgdt gdtr
 mov %cr4,%eax
 or $0x620,%eax
 mov %eax,%cr4
 mov $pml4,%eax
 mov %eax,%cr3
 mov $0xc0000080,%ecx
 rdmsr
#if defined(EXTERNAL_EXPAT) || defined(PYUMI_ROM1) || defined(PYUMI_ROM2)
 or $0x900,%eax
#else
 or $0x100,%eax
#endif
 wrmsr
 mov %cr0,%eax
 or $0x80010000,%eax
 mov %eax,%cr0
 ljmp $8,$long_entry
.code64
long_entry:
 mov $16,%ax
 mov %ax,%ds
 mov %ax,%es
 mov %ax,%ss
 mov $0x90000,%rsp
#ifdef PYUMI_NATIVE_TLS
 /* Establish x86-64 ELF variant-II TLS for the source-built core. The
    template contains .tdata; zero the .tbss and padded TLS tail. */
 mov $__tls_zero_start,%rdi
 mov $__tls_tcb,%rcx
 sub %rdi,%rcx
 xor %eax,%eax
 rep stosb
 mov $__tls_tcb,%rax
 mov %rax,(%rax)
 mov %rax,%rdx
 shr $32,%rdx
 mov $0xc0000100,%ecx
 wrmsr
 /* Enable x87/SSE; CPython uses binary64 and SSE register operations. */
 mov %cr0,%rax
 and $~12,%rax
 or $2,%rax
 mov %rax,%cr0
 fninit
 ldmxcsr pyumi_mxcsr(%rip)
#endif
 mov %esi,%edi
 call guest_main
1: cli
 hlt
 jmp 1b
#ifdef PYUMI_NATIVE_TLS
.align 4
pyumi_mxcsr: .long 0x1f80
#endif
.align 8
gdt: .quad 0,0x00af9a000000ffff,0x00cf92000000ffff
gdtr: .word 23
 .long gdt
.section .bss,"aw",@nobits
.align 4096
pml4: .skip 4096
pdpt: .skip 4096
pd0: .skip 4096
pd1: .skip 4096
pd2: .skip 4096
pd3: .skip 4096
#if defined(PYUMI_ROM1) || defined(PYUMI_ROM2)
.global pd4
#endif
pd4: .skip 4096
.section .note.GNU-stack,"",@progbits

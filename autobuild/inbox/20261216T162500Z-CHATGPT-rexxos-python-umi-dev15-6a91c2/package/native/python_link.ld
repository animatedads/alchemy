/* BIOS3 template: real source core, executable 4 MiB, variant-II TLS. */
ENTRY(_start)
SECTIONS {
 . = 0x400000;
 .text : { KEEP(*(.boot)) *(.text*) }
 .rodata : { *(.rodata*) }
 . = ALIGN(4096);
 .data : { *(.data*) *(.got*) }
 .tdata ALIGN(64) : { __tls_start = .; *(.tdata*) }
 .tbss : { __tls_zero_start = .; *(.tbss*) *(.tcommon) . = ALIGN(64); __tls_end = .; }
 .tcb __tls_end (NOLOAD) : { __tls_tcb = .; . += 64; }
 .bss : { *(.bss*) *(COMMON) }
 __guest_end = .;
 ASSERT(__guest_end <= 40M, "guest exceeds the 40 MiB template")
 ASSERT((__tls_tcb - __tls_start) % 64 == 0, "TLS alignment")
 /DISCARD/ : { *(.eh_frame*) *(.comment*) *(.note*) }
}

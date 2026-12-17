ENTRY(_start)
SECTIONS {
 . = 0x400000;
 .text : { KEEP(*(.boot)) *(.text*) }
 .rodata : { *(.rodata*) }
 . = ALIGN(4096);
 .data : { *(.data*) }
 .bss : { *(.bss*) *(COMMON) }
 /DISCARD/ : { *(.eh_frame*) *(.comment*) *(.note*) }
}

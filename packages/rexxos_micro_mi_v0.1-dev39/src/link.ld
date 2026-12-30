ENTRY(_start)
PHDRS { text PT_LOAD FLAGS(5); data PT_LOAD FLAGS(6); }
SECTIONS {
 . = 1M;
 .multiboot : { KEEP(*(.multiboot)) } :text
 .text ALIGN(16) : { *(.text.boot) *(.text .text.*) } :text
 .rodata ALIGN(16) : { *(.rodata .rodata.*) } :text
 . = ALIGN(4096);
 .data : { *(.data .data.*) } :data
 .init_array ALIGN(8) : { __init_array_start = .; KEEP(*(SORT_BY_INIT_PRIORITY(.init_array.*))) KEEP(*(.init_array)) __init_array_end = .; } :data
 .bss (NOLOAD) : { *(.bss .bss.*) *(COMMON) } :data
 /DISCARD/ : { *(.eh_frame*) *(.comment) *(.note*) }
}

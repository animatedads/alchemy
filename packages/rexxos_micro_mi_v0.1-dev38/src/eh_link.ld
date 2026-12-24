ENTRY(_start)
PHDRS { text PT_LOAD FLAGS(5); data PT_LOAD FLAGS(6); }
SECTIONS {
 . = 1M;
 __umi_map_start = .;
 .multiboot : { KEEP(*(.multiboot)) } :text
 .text ALIGN(16) : { *(.text.boot) *(.text .text.*) } :text
 .rodata ALIGN(16) : { *(.rodata .rodata.*) } :text
 .eh_frame_hdr ALIGN(8) : { __umi_eh_header = .; *(.eh_frame_hdr) } :text
 .eh_frame ALIGN(8) : { KEEP(*(.eh_frame .eh_frame.*)) } :text
 .gcc_except_table ALIGN(8) : { *(.gcc_except_table .gcc_except_table.*) } :text
 . = ALIGN(4096);
 .data : { *(.data .data.*) } :data
 .init_array ALIGN(8) : { __init_array_start = .; KEEP(*(SORT_BY_INIT_PRIORITY(.init_array.*))) KEEP(*(.init_array)) __init_array_end = .; } :data
 .bss (NOLOAD) : { *(.bss .bss.*) *(COMMON) } :data
 __umi_map_end = .;
 /DISCARD/ : { *(.comment) *(.note*) }
}

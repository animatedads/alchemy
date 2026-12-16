/* rexxos_umi_ga guest: ChatGPT's link.ld (umi_shared_image v0.1-dev1), linked at 4 MiB where Muse's µMI BIOS 3
   jumps (0x400010).  Arena [8 MiB, 32 MiB) is outside the image: build.sh checks _end <= 0x800000. */
ENTRY(_start)
PHDRS { text PT_LOAD FLAGS(5); data PT_LOAD FLAGS(6); }
SECTIONS {
 . = 0x400000;
 .multiboot : { KEEP(*(.multiboot)) } :text
 .text ALIGN(16) : { *(.text.boot) *(.text .text.*) } :text
 .rodata ALIGN(16) : { *(.rodata .rodata.*) } :text
 . = ALIGN(4096);
 .data : { *(.data .data.*) } :data
 .init_array ALIGN(8) : { __init_array_start = .; KEEP(*(SORT_BY_INIT_PRIORITY(.init_array.*))) KEEP(*(.init_array)) __init_array_end = .; } :data
 .bss (NOLOAD) : { *(.bss .bss.*) *(COMMON) } :data
 _end = .;
 /DISCARD/ : { *(.eh_frame*) *(.comment) *(.note*) }
}

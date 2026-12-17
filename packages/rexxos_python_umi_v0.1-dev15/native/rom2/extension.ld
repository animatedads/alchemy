/* All imports are resolved offline against the exact booted core's exports. */
ENTRY(PyInit_umi_counter)
PHDRS { code PT_LOAD FLAGS(5); constants PT_LOAD FLAGS(4); state PT_LOAD FLAGS(6); }
SECTIONS {
 . = 0x102000000;
 .text : { KEEP(*(.entry)) *(.text*) } :code
 ASSERT(PyInit_umi_counter == 0x102000000,"entry not at profile address")
 ASSERT(. <= 0x102200000,"text overflow")
 . = 0x102200000;
 .rodata : { KEEP(*(.rom_header)) *(.rodata*) } :constants
 ASSERT(header == 0x102200000,"header not at profile address")
 ASSERT(. <= 0x102400000,"constant overflow")
 . = 0x103000000;
 .data : { KEEP(*(.state_header)) *(.data*) *(.got*) } :state
 .bss : { *(.bss*) *(COMMON) } :state
 ASSERT(state_header == 0x103000000,"state header not at profile address")
 ASSERT(. <= 0x103200000,"state overflow")
 /DISCARD/ : { *(.eh_frame*) *(.comment*) *(.note*) }
}

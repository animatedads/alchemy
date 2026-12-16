/* Fixed-address sealed library candidate. Separate 2 MiB mapping units. */
ENTRY(umi_expat_run)
PHDRS { text PT_LOAD FLAGS(5); ro PT_LOAD FLAGS(4); data PT_LOAD FLAGS(6); }
SECTIONS {
 . = 0x102000000;
 .text : { KEEP(*(.entry)) *(.text*) } :text
 ASSERT(umi_expat_run == 0x102000000, "entry mismatch")
 ASSERT(. <= 0x102200000,"ROM code exceeds capacity")
 . = 0x102200000;
 .rodata : { *(.rodata*) *(.data.rel.ro*) } :ro
 ASSERT(. <= 0x102400000,"ROM constants exceed capacity")
 . = 0x103000000;
 .data : { *(.data*) *(.got*) } :data
 .bss : { *(.bss*) *(COMMON) } :data
 ASSERT(. <= 0x103800000,"private RAM exceeds capacity")
 /DISCARD/ : { *(.eh_frame*) *(.comment*) *(.note*) }
}

/* Provider is linked separately, with independently provisioned private state. */
ENTRY(counter_push)
PHDRS { code PT_LOAD FLAGS(5); constants PT_LOAD FLAGS(4); state PT_LOAD FLAGS(6); }
SECTIONS {
 . = 0x102400000;
 .text : { KEEP(*(.text.counter_push)) *(.text*) } :code
 ASSERT(counter_push == 0x102400000,"provider entry")
 ASSERT(. <= 0x102600000,"provider text capacity")
 . = 0x102600000;
 .rodata : { KEEP(*(.provider_header)) *(.rodata*) } :constants
 ASSERT(provider_header == 0x102600000,"provider header")
 ASSERT(. <= 0x102800000,"provider const capacity")
 . = 0x103200000;
 .data : { KEEP(*(.state_header)) *(.data*) *(.got*) } :state
 .bss : { *(.bss*) *(COMMON) } :state
 ASSERT(provider_state_header == 0x103200000,"provider state header")
 ASSERT(. <= 0x103400000,"provider state capacity")
 /DISCARD/ : { *(.eh_frame*) *(.comment*) *(.note*) }
}

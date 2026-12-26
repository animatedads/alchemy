ENTRY(_start)
SECTIONS {
  . = 0x400000;
  .multiboot : { *(.multiboot) }
  .text : { *(.text.boot) *(.text*) }
  .rodata : { *(.rodata*) }
  .data : { *(.data*) }
  .bss : { *(.bss*) *(COMMON) }
}

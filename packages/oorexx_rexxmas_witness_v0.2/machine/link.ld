PHDRS { text PT_LOAD FLAGS(5); fixed PT_LOAD FLAGS(4); data PT_LOAD FLAGS(6); }
SECTIONS {
  . = 0x401000; .text : { *(.text*) } :text
  . = ALIGN(0x1000); .rodata : { *(.rodata*) } :fixed
  . = ALIGN(0x1000); .data : { *(.data*) BYTE(0) *(.bss*) *(COMMON) } :data
  /DISCARD/ : { *(.comment) *(.note*) *(.eh_frame*) *(.llvm*) }
}
